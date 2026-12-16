using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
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
        public void Play(CancellationToken token, string messageEnglish, string messageHindi, string messageRegional)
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

            int rowsPerPage = Math.Max(1, _renderer.RowsPerPage - 1); // reserve the final physical row for the ticker

            if (data.Rows.Count == 0)
            {
                _status("TRAININFO: no trains | PTO " + pto.ToString("0.#") + " s" + notes, token);
                foreach (string language in languages)
                {
                    var emptyRows = new TrainRowView[_renderer.RowsPerPage];
                    emptyRows[0] = new TrainRowView { Status = "NO TRAIN INFORMATION", FullWidth = true };
                    emptyRows = AddTickerRow(emptyRows,
                        SelectMessage(language, messageEnglish, messageHindi, messageRegional), data.Palette);
                    ShowFrameFor(emptyRows, data.Palette, language, pto, token);
                }
                return;
            }

            List<List<TrainInfoRow>> pages = Paginate(data.Rows, rowsPerPage);
            int pageCount = pages.Count;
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

                List<TrainInfoRow> trains = pages[pageIndex];
                TrainInfoPage page = _renderer.PreparePage(trains, language, rowsPerPage);
                string tickerText = SelectMessage(language, messageEnglish, messageHindi, messageRegional);
                page.Frame0 = AddTickerRow(page.Frame0, tickerText, data.Palette);
                if (page.Frame1 != null)
                    page.Frame1 = AddTickerRow(page.Frame1, tickerText, data.Palette);

                _status("TRAININFO: " + LanguageName(language) + " | page " + (pageIndex + 1) + "/" + pageCount +
                        " | " + data.Rows.Count + " train(s) | PTO " + screenSeconds.ToString("0.#") + " s | screen " +
                        (step + 1) + "/" + sequence.Count + notes, token);

                if (page.HasFlip)
                {
                    try
                    {
                        ShowFrameFor(page.Frame0, data.Palette, language, screenSeconds / 2.0, token);
                    }
                    catch (Exception ex)
                    {

                        throw;
                    }

                    ShowFrameFor(page.Frame1, data.Palette, language, screenSeconds / 2.0, token);
                }
                else
                {
                    ShowFrameFor(page.Frame0, data.Palette, language, screenSeconds, token);
                }
            }
        }

        // Fills pages in order, but keeps merged trains on the same page as their first train.
        private static List<List<TrainInfoRow>> Paginate(List<TrainInfoRow> rows, int rowsPerPage)
        {
            var pages = new List<List<TrainInfoRow>>();
            var page = new List<TrainInfoRow>();

            for (int i = 0; i < rows.Count;)
            {
                int end = i + 1;
                while (end < rows.Count && rows[end].MergedWith.Length > 0)
                    end++;
                int size = end - i;

                // Start a new page if the group does not fit here but would fit on an empty one.
                if (page.Count > 0 && size <= rowsPerPage && page.Count + size > rowsPerPage)
                {
                    pages.Add(page);
                    page = new List<TrainInfoRow>();
                }

                for (; i < end; i++)
                {
                    if (page.Count == rowsPerPage)
                    {
                        pages.Add(page);
                        page = new List<TrainInfoRow>();
                    }
                    page.Add(rows[i]);
                }
            }

            if (page.Count > 0)
                pages.Add(page);
            return pages;
        }

        private static string SelectMessage(string language, string english, string hindi, string regional)
        {
            string selected = language == TrainInfoText.Hindi ? hindi :
                language == TrainInfoText.Regional ? regional : english;

            if (!string.IsNullOrWhiteSpace(selected))
                return TrainInfoText.Sanitize(selected);

            if (language == TrainInfoText.Hindi)
                return "भारतीय रेलवे में आपका स्वागत है";

            // The regional language varies by station. Prefer the supplied English message if the
            // regional translation is absent; do not guess whether the regional script is Marathi,
            // Gujarati, Tamil, or another language.
            if (language == TrainInfoText.Regional && !string.IsNullOrWhiteSpace(english))
                return TrainInfoText.Sanitize(english);

            return "Welcome to Indian Railways";
        }

        private TrainRowView[] AddTickerRow(TrainRowView[] rows, string message, TrainInfoPalette palette)
        {
            // Train rows are prepared for the available train slots (physical rows minus one).
            // Expand to the renderer's full height and put the ticker in the final physical row.
            var completeRows = new TrainRowView[_renderer.RowsPerPage];
            if (rows != null && completeRows.Length > 1)
                Array.Copy(rows, completeRows, Math.Min(rows.Length, completeRows.Length - 1));

            completeRows[completeRows.Length - 1] = new TrainRowView
            {
                Status = message,
                FullWidth = true,
                IsTicker = true,
                StatusColor = palette == null ? (Color?)null : palette.MessageLine
            };
            return completeRows;
        }

        // Render -> Present repeatedly while the screen's PTO elapses, advancing the ticker only
        // while playback is running. The pause/resume event therefore pauses both PTO and marquee.
        private void ShowFrameFor(TrainRowView[] rows, TrainInfoPalette palette, string language,
            double seconds, CancellationToken token)
        {
            double remainingMs = Math.Max(0.0, seconds) * 1000.0;
            double offsetPixels = 0.0;
            var interval = Stopwatch.StartNew();

            while (remainingMs > 0 && !token.IsCancellationRequested)
            {
                if (!_resume.IsSet)
                {
                    _resume.Wait(token);
                    interval.Restart();
                    continue;
                }

                using (OpenCvSharp.Mat frame = _renderer.Render(rows, palette, language, (float)offsetPixels))
                    _present(frame);

                token.WaitHandle.WaitOne(40);
                if (_resume.IsSet)
                {
                    double elapsed = interval.Elapsed.TotalMilliseconds;
                    remainingMs -= elapsed;
                    offsetPixels += elapsed * 0.024; // 24 pixels per second
                }
                interval.Restart();
            }

            token.ThrowIfCancellationRequested();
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