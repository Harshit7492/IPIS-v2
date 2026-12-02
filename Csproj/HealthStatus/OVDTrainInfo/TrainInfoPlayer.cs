using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Threading;

namespace IPISv2.HealthStatus.OVDTrainInfo
{
    /// <summary>
    /// Plays ONE TRAININFO playlist item and returns, so the playlist worker simply continues with the next item.
    /// It runs on the playlist worker thread (never the UI thread) and is shared by the VDB and AVDB controls:
    ///
    ///   load USP_GET_LIVE_DATA_OVD + OVDLINECOLORS once
    ///   -> for every configured language: render the complete table, Present() it, hold it for PTO
    ///   -> return (the item is finished)
    ///
    /// A status that flips (Terminated At / Diverted / Change of Source / Rescheduled) splits the PTO of that screen
    /// in two halves, like MLDB: the status first, then the station or the times. The PTO of a screen is never
    /// shortened or extended by it.
    ///
    /// Cancellation (playlist refresh, stop, dispose) is honoured while the query runs, while rendering and during
    /// every delay: the delays wait on the cancellation token and never block the UI. Pausing the preview pauses the
    /// PTO countdown as well (same as a still image).
    /// </summary>
    internal sealed class TrainInfoPlayer : IDisposable
    {
        // PTO from the database is the time ONE complete table in ONE language is shown (60 s, languages E+H+R ->
        // 60 s each). MLDB instead shares the PTO between the languages (PTO / number of languages).
        // true = MLDB behaviour, false = PTO per language (what the task describes).
        private static readonly bool DividePtoAmongLanguages = false;

        // When there are more trains than fit on a screen: true = page 1 in every language, then page 2 ... (MLDB);
        // false = every page of language 1, then every page of language 2 ...
        private static readonly bool PageMajor = true;

        private const double DefaultPtoSeconds = 10.0;  // only used when the database gives no usable PTO
        private const double RetryWaitSeconds = 3.0;    // pause after a failed load, so a broken item never spins

        private readonly TrainInfoRenderer _renderer;
        private readonly Action<OpenCvSharp.Mat> _present;
        private readonly ManualResetEventSlim _resume;
        private readonly Action<string, CancellationToken> _status;

        /// <param name="present">The board's existing preview: mat => _preview.Present(mat). It copies the Mat.</param>
        /// <param name="resume">The control's pause/resume event (set = playing).</param>
        /// <param name="status">The control's PostStatus.</param>
        public TrainInfoPlayer(int width, int height, int rowHeight,
            Action<OpenCvSharp.Mat> present, ManualResetEventSlim resume, Action<string, CancellationToken> status)
        {
            _renderer = new TrainInfoRenderer(width, height, rowHeight);
            _present = present;
            _resume = resume;
            _status = status;
        }

        /// <summary>Plays the item once. Throws OperationCanceledException when cancelled (the caller ignores it).</summary>
        public void Play(CancellationToken token)
        {
            _status("TRAININFO: loading train information...", token);

            TrainInfoSnapshot data;
            try
            {
                data = TrainInfoRepository.Load(token);
            }
            catch (OperationCanceledException)
            {
                throw;
            }
            catch (Exception ex)
            {
                // A database problem must never stop the playlist: report it, wait a moment, move on to the next item.
                _status("TRAININFO: could not load train information: " + ex.Message, token);
                Delay(RetryWaitSeconds, token);
                return;
            }

            token.ThrowIfCancellationRequested();

            List<string> languages = TrainInfoText.ParseLanguages(data.Settings.Lang);
            double pto = data.Settings.Pto > 0 ? data.Settings.Pto : DefaultPtoSeconds;
            string notes = BuildNotes(data);

            if (data.Rows.Count == 0)
            {
                // Empty result: show an empty table with a message, once, for one PTO.
                ShowFrame(TrainInfoText.MessageRows("NO TRAIN INFORMATION"), data.Palette);
                _status("TRAININFO: no trains | PTO " + pto.ToString("0.#") + " s" + notes, token);
                Delay(pto, token);
                return;
            }

            int rowsPerPage = _renderer.RowsPerPage;
            int pageCount = (data.Rows.Count + rowsPerPage - 1) / rowsPerPage;
            double screenSeconds = DividePtoAmongLanguages ? pto / languages.Count : pto;

            // The order in which (page, language) screens are shown.
            var sequence = new List<KeyValuePair<int, string>>();
            if (PageMajor)
            {
                for (int p = 0; p < pageCount; p++)
                    foreach (string language in languages)
                        sequence.Add(new KeyValuePair<int, string>(p, language));
            }
            else
            {
                foreach (string language in languages)
                    for (int p = 0; p < pageCount; p++)
                        sequence.Add(new KeyValuePair<int, string>(p, language));
            }

            for (int step = 0; step < sequence.Count; step++)
            {
                token.ThrowIfCancellationRequested();

                int pageIndex = sequence[step].Key;
                string language = sequence[step].Value;

                var trains = data.Rows.GetRange(pageIndex * rowsPerPage,
                    Math.Min(rowsPerPage, data.Rows.Count - pageIndex * rowsPerPage));
                TrainInfoPage page = _renderer.PreparePage(trains, language);

                _status("TRAININFO: " + LanguageName(language) + " | page " + (pageIndex + 1) + "/" + pageCount +
                        " | " + data.Rows.Count + " train(s) | PTO " + screenSeconds.ToString("0.#") + " s | screen " +
                        (step + 1) + "/" + sequence.Count + notes, token);

                if (page.HasFlip)
                {
                    try
                    {
                        ShowFrame(page.Frame0, data.Palette);
                    }
                    catch (Exception ex)
                    {

                        throw;
                    }
                    
                    Delay(screenSeconds / 2.0, token);
                    ShowFrame(page.Frame1, data.Palette);
                    Delay(screenSeconds / 2.0, token);
                }
                else
                {
                    ShowFrame(page.Frame0, data.Palette);
                    Delay(screenSeconds, token);
                }
            }
        }

        // Render -> Present. The preview copies the Mat, so it is disposed straight away.
        private void ShowFrame(TrainRowView[] rows, TrainInfoPalette palette)
        {
            using (OpenCvSharp.Mat frame = _renderer.Render(rows, palette))
                _present(frame);
        }

        // Cancellation-aware, pause-aware delay: only time spent playing counts (like PlayImage).
        private void Delay(double seconds, CancellationToken token)
        {
            double remainingMs = Math.Max(0.0, seconds) * 1000.0;
            var interval = Stopwatch.StartNew();

            while (remainingMs > 0 && !token.IsCancellationRequested)
            {
                if (!_resume.IsSet)
                {
                    _resume.Wait(token);
                    interval.Restart();
                    continue;
                }

                token.WaitHandle.WaitOne(25);
                if (_resume.IsSet)
                    remainingMs -= interval.Elapsed.TotalMilliseconds;
                interval.Restart();
            }

            token.ThrowIfCancellationRequested();
        }

        private static string LanguageName(string code)
        {
            if (code == TrainInfoText.Hindi) return "Hindi";
            if (code == TrainInfoText.Regional) return "Regional";
            return "English";
        }

        // Short text appended to the status line: where the colours came from and anything that was missing.
        private static string BuildNotes(TrainInfoSnapshot data)
        {
            string notes = " | colours: " + data.Palette.Source;
            if (data.Warnings.Count > 0)
                notes += " | " + data.Warnings.Count + " warning(s): " + data.Warnings[0];
            return notes;
        }

        public void Dispose()
        {
            _renderer.Dispose();
        }
    }
}
