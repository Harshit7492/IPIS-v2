using Helper;
using IPISv2.HealthStatus.OVDTrainInfo;
using OpenCvSharp;
using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;
using CvRect = OpenCvSharp.Rect;
using CvSize = OpenCvSharp.Size;

namespace IPISv2
{
    /// <summary>
    /// UI-only mixed image/video playlist manager and RGB LED-matrix preview.
    /// Canvas: 1 board x (4 panels x 96 px) by (5 panels x 32 px) = 384 x 160 LEDs.
    ///
    /// Pipeline (three stages, so a slow stage never freezes the picture):
    ///   1. Decoder thread  : FFmpeg decode -> scale to 384x160 LED canvas -> bounded queue (8 frames)
    ///   2. Presenter thread: paces frames on a 1 ms accurate clock, presents frames at source timing and renders LED dots
    ///                        directly into a pre-allocated Format32bppPArgb bitmap (no per-frame allocation)
    ///   3. UI thread       : blits the finished bitmap 1:1 (no scaling, no colour matrix)
    /// </summary>
    public sealed class AvdbLivePreviewControl : UserControl
    {
        private const int PreviewWidth = 384;
        private const int PreviewHeight = 160;
        private const double MaxDisplayFps = 30.0; // AVDB preview refresh limit
        private const int QueueDepth = 8;          // decoder may run this many frames ahead; absorbs decode spikes
        private const int PrebufferFrames = 5;     // frames queued before the presentation clock starts
        private const long FrameBytes = PreviewWidth * PreviewHeight * 3L;
        // false = every frame is shown, in order: nothing is skipped on purpose. If the PC cannot keep up,
        // playback runs a little slower instead of skipping. true = skip late frames to stay in time.
        private static readonly bool SkipLateFrames = false;
        // Whole clips are decoded once into RAM at LED size (184 KB per frame) so playback never waits on the decoder.
        private static readonly long ClipCacheBudgetBytes = (Environment.Is64BitProcess ? 384L : 128L) * 1024 * 1024;

        private static readonly int[] CellSizes = { 1, 2, 3, 4, 6, 8 }; // screen pixels per LED

        private enum VideoFitMode { Stretch = 0, Fit = 1, Fill = 2 }

        [DllImport("winmm.dll", EntryPoint = "timeBeginPeriod")]
        private static extern uint TimeBeginPeriod(uint milliseconds);

        [DllImport("winmm.dll", EntryPoint = "timeEndPeriod")]
        private static extern uint TimeEndPeriod(uint milliseconds);

        private readonly LedFramePreview _preview = new LedFramePreview();
        private readonly Label _status = new Label();
        private readonly TrackBar _brightness = new TrackBar();
        private readonly ComboBox _cellCombo = new ComboBox();
        private readonly ComboBox _fitCombo = new ComboBox();
        private readonly CheckBox _gridCheck = new CheckBox();

        private readonly System.Windows.Forms.Timer _playlistRefreshTimer =
            new System.Windows.Forms.Timer();
        private readonly object _playlistLock = new object();
        private PlaylistMediaItem[] _playlist = Array.Empty<PlaylistMediaItem>();
        private string _playlistSignature = string.Empty;
        private int _activeBoardCount;
        private int _refreshing;
        private CancellationTokenSource _playbackCancellation;
        private Task _playbackTask;
        private readonly ManualResetEventSlim _playbackResume = new ManualResetEventSlim(true);
        private volatile int _fitMode = (int)VideoFitMode.Stretch;
        private double _decodeMsAvg;
        private readonly List<ClipCache> _clipCaches = new List<ClipCache>(); // guarded by lock (_clipCaches)
        private const int TrainInfoRowHeight = 16;                 // LED rows per TRAININFO table row (10 trains on a 160-LED-high board)
        private TrainInfoPlayer _trainInfoPlayer;                  // created on first TRAININFO item, disposed with the control

        private sealed class PlaylistMediaItem
        {
            public int PlaylistID { get; set; }
            public string PlaylistName { get; set; }
            public int ItemID { get; set; }
            public string AdvType { get; set; }
            public string FilePath { get; set; }
            public int PlayDuration { get; set; }
            public string MessageEnglish { get; set; }
            public string MessageHindi { get; set; }
            public string MessageRegional { get; set; }
        }

        private sealed class PlaylistLoadResult
        {
            public int ActiveBoardCount { get; set; }
            public List<PlaylistMediaItem> Items { get; set; } = new List<PlaylistMediaItem>();
        }

        private sealed class ClipCache : IDisposable
        {
            public string FilePath;
            public long Stamp;
            public int FitMode;
            public double SourceFps;
            public double PresentMs;
            public readonly List<Mat> Frames = new List<Mat>();
            public long Bytes { get { return (long)Frames.Count * FrameBytes; } }

            public void Dispose()
            {
                foreach (Mat f in Frames) f.Dispose();
                Frames.Clear();
            }
        }

        public AvdbLivePreviewControl()
        {
            BuildInterface();

            _playlistRefreshTimer.Interval = 5000;
            _playlistRefreshTimer.Tick += async (s, e) => await RefreshPlaylistAsync();
            Load += async (s, e) =>
            {
                await RefreshPlaylistAsync();
                _playlistRefreshTimer.Start();
            };
        }

        private void BuildInterface()
        {
            BackColor = Color.FromArgb(242, 245, 249);
            Dock = DockStyle.Fill;

            var root = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 3,
                Padding = new Padding(12),
                BackColor = BackColor
            };
            root.RowStyles.Add(new RowStyle(SizeType.Absolute, 52));
            root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            root.RowStyles.Add(new RowStyle(SizeType.Absolute, 30));
            Controls.Add(root);

            // Only display configuration remains. Media is loaded from dbo.usp_GetAVDBModule.
            var toolbar = new FlowLayoutPanel
            {
                Dock = DockStyle.Fill,
                WrapContents = false,
                FlowDirection = FlowDirection.LeftToRight,
                Padding = new Padding(0, 7, 0, 0)
            };

            toolbar.Controls.Add(MakeToolbarLabel("Brightness"));
            _brightness.Minimum = 10;
            _brightness.Maximum = 100;
            _brightness.Value = 100;
            _brightness.TickFrequency = 10;
            _brightness.Width = 120;
            _brightness.Height = 34;
            _brightness.ValueChanged += (s, e) => _preview.Brightness = _brightness.Value / 100f;
            toolbar.Controls.Add(_brightness);
            toolbar.Controls.Add(MakeSpacer(12));

            toolbar.Controls.Add(MakeToolbarLabel("LED size"));
            _cellCombo.DropDownStyle = ComboBoxStyle.DropDownList;
            _cellCombo.Width = 65;
            foreach (int size in CellSizes) _cellCombo.Items.Add(size + " px");
            _cellCombo.SelectedIndexChanged += (s, e) =>
            {
                if (_cellCombo.SelectedIndex >= 0)
                    _preview.CellSize = CellSizes[_cellCombo.SelectedIndex];
            };
            _cellCombo.SelectedIndex = 3;
            toolbar.Controls.Add(_cellCombo);
            toolbar.Controls.Add(MakeSpacer(12));

            toolbar.Controls.Add(MakeToolbarLabel("Scaling"));
            _fitCombo.DropDownStyle = ComboBoxStyle.DropDownList;
            _fitCombo.Width = 125;
            _fitCombo.Items.AddRange(new object[] { "Stretch", "Fit (keep ratio)", "Fill (crop)" });
            _fitCombo.SelectedIndexChanged += (s, e) =>
            {
                if (_fitCombo.SelectedIndex >= 0)
                    _fitMode = _fitCombo.SelectedIndex;
            };
            _fitCombo.SelectedIndex = 0;
            toolbar.Controls.Add(_fitCombo);
            toolbar.Controls.Add(MakeSpacer(12));

            _gridCheck.Text = "Panel grid";
            _gridCheck.AutoSize = true;
            _gridCheck.Checked = true;
            _gridCheck.Margin = new Padding(3, 6, 3, 0);
            _gridCheck.ForeColor = Color.FromArgb(55, 65, 80);
            _gridCheck.CheckedChanged += (s, e) => _preview.ShowPanelGrid = _gridCheck.Checked;
            toolbar.Controls.Add(_gridCheck);
            root.Controls.Add(toolbar, 0, 0);

            var previewPanel = new TableLayoutPanel
            {
                Dock = DockStyle.Fill,
                ColumnCount = 1,
                RowCount = 2,
                BackColor = Color.White,
                Padding = new Padding(12)
            };
            previewPanel.RowStyles.Add(new RowStyle(SizeType.Absolute, 34));
            previewPanel.RowStyles.Add(new RowStyle(SizeType.Percent, 100));

            var previewTitle = new Label
            {
                Text = "AVDB LIVE PREVIEW  |  384 × 160 RGB LED CANVAS  (1 board × 4 × 5 panels; each panel 96 × 32)",
                Dock = DockStyle.Fill,
                Font = new Font("Segoe UI", 10F, FontStyle.Bold),
                ForeColor = Color.FromArgb(40, 55, 75),
                TextAlign = ContentAlignment.MiddleLeft
            };
            _preview.Dock = DockStyle.Fill;
            previewPanel.Controls.Add(previewTitle, 0, 0);
            previewPanel.Controls.Add(_preview, 0, 1);
            root.Controls.Add(previewPanel, 0, 1);

            _status.Dock = DockStyle.Fill;
            _status.TextAlign = ContentAlignment.MiddleLeft;
            _status.ForeColor = Color.FromArgb(75, 85, 100);
            _status.Text = "Connecting to AVDB playlist...";
            root.Controls.Add(_status, 0, 2);
        }

        private static Label MakeToolbarLabel(string value)
        {
            return new Label
            {
                Text = value,
                AutoSize = true,
                Padding = new Padding(0, 9, 0, 0),
                ForeColor = Color.FromArgb(55, 65, 80)
            };
        }

        private async Task RefreshPlaylistAsync()
        {
            if (IsDisposed || Interlocked.Exchange(ref _refreshing, 1) != 0)
                return;

            try
            {
                await RefreshHsrAsync(); // HSR first: the matrix is drawn with the fault crosses
                if (IsDisposed || Disposing)
                    return;

                PlaylistLoadResult result = await Task.Run(LoadPlaylistFromDatabase);
                if (IsDisposed || Disposing)
                    return;

                string signature = BuildPlaylistSignature(result.Items);
                _activeBoardCount = result.ActiveBoardCount;

                if (signature == _playlistSignature)
                {
                    _status.Text = "AVDB: " + _activeBoardCount +
                        " active board(s) | Playlist items: " + _playlist.Length +
                        " | Auto-refresh: 5 sec" + _hsrSummary;
                    return;
                }

                await StopPlaylistAsync();
                if (IsDisposed || Disposing)
                    return;

                _playlist = result.Items.ToArray();
                _playlistSignature = signature;

                if (_playlist.Length == 0)
                {
                    ClearPreview();
                    _status.Text = "AVDB: " + _activeBoardCount +
                        " active board(s) | No playlist items returned by dbo.usp_GetAVDBModule.";
                    return;
                }

                _playbackCancellation = new CancellationTokenSource();
                CancellationToken token = _playbackCancellation.Token;
                PlaylistMediaItem[] snapshot = _playlist.ToArray();

                _status.Text = "AVDB: " + _activeBoardCount +
                    " active board(s) | Starting playlist: " + snapshot.Length + " item(s).";

                _playbackTask = Task.Factory.StartNew(
                    () => PlaylistWorker(snapshot, token),
                    token,
                    TaskCreationOptions.LongRunning,
                    TaskScheduler.Default);
            }
            catch (Exception ex)
            {
                if (!IsDisposed)
                    _status.Text = "Could not load AVDB playlist: " + ex.Message;
            }
            finally
            {
                Interlocked.Exchange(ref _refreshing, 0);
            }
        }

        // ------------------------------------------------------------------------------------------------
        // HSR (hardware status report): LEDs reported shorted / open are marked with a red cross on the matrix.
        // dbo.USP_GET_HSR_LIST returns the log of HSR strings, newest first. One string holds one entry per
        // faulty module, joined by '#':
        //     S-L<line>R<row>C<col>   short             O-L<line>R<row>C<col>   open LED(s)
        //     E-L<line>           failed module/panel   E-CFG               configuration error (no place on the matrix)
        //     All OK              nothing faulty
        // <line> is the band of modules (1-based, from the top), <row> the LED row inside that band (1-based) and <col>
        // the LED column (1-based, restarts at 1 on every board).
        // HsrMarkExactLed = true : the single LED at line / row / col gets the cross.
        // HsrMarkExactLed = false: the whole module that contains that LED is crossed out. Use this when the device only
        //                          reports the MODULE (row 1 + the module's first column): such an HSR does not say which
        //                          LED is bad, and an exact-LED cross would then sit on the module's first LED.
        // ------------------------------------------------------------------------------------------------
        private const string HsrDeviceType = "AVD";   // value passed as @DeviceType to dbo.USP_GET_HSR_LIST (confirm)
        private const int HsrRefreshSeconds = 30;      // how often the HSR is re-read (the CDC posts it about every 5 s)
        private const int HsrMaxRows = 300;            // the procedure returns the whole history: only the newest rows are read
        private const int ModuleWidth = 96;             // LEDs per module, horizontally
        private const int ModuleHeight = 32;            // LEDs per module, vertically
        private const int BoardWidth = 384;             // LEDs per board; column addresses restart at 1 on every board
        private const int BoardCount = PreviewWidth / BoardWidth;
        private static readonly bool HsrMarkExactLed = true;   // see the notes above
        // Display IP of each board in board order (index 0 = leftmost board). Leave empty to assign boards by IP order.
        private static readonly string[] BoardDisplayIps = new string[0];

        private static readonly Regex HsrTokenRx = new Regex(
            @"^\s*([SOE])\s*-\s*L(\d+)(?:\s*R(\d+)\s*C(\d+))?\s*$", RegexOptions.IgnoreCase | RegexOptions.Compiled);

        private DateTime _hsrLoadedAt = DateTime.MinValue;
        private string _hsrSummary = string.Empty;

        private sealed class HsrEntry
        {
            public string DisplayIp;
            public string Hsr;
        }

        // Called before the playlist (and so before the matrix is drawn). A failure here never blocks playback:
        // the crosses from the last good read stay on screen.
        private async Task RefreshHsrAsync()
        {
            if ((DateTime.UtcNow - _hsrLoadedAt).TotalSeconds < HsrRefreshSeconds)
                return;
            _hsrLoadedAt = DateTime.UtcNow;

            try
            {
                List<HsrEntry> entries = await Task.Run(() => LoadHsrFromDatabase());
                if (IsDisposed || Disposing)
                    return;

                Rectangle[] rects;
                string summary;
                BuildHsrFaults(entries, out rects, out summary);
                _hsrSummary = summary;
                _preview.SetFaults(rects);
            }
            catch (Exception ex)
            {
                if (!IsDisposed)
                    _hsrSummary = "  |  HSR unavailable: " + ex.Message;
            }
        }

        // Newest HSR per display IP. Runs on a background thread.
        private static List<HsrEntry> LoadHsrFromDatabase()
        {
            var latest = new Dictionary<string, HsrEntry>(StringComparer.OrdinalIgnoreCase);

            using (var connection = new SqlConnection(Config._dbSelfConnection))
            {
                connection.Open();
                using (var command = new SqlCommand("dbo.USP_GET_HSR_LIST", connection))
                {
                    command.CommandType = CommandType.StoredProcedure;
                    command.CommandTimeout = 30;
                    command.Parameters.Add("@DeviceType", SqlDbType.NVarChar, 100).Value = HsrDeviceType;

                    using (SqlDataReader reader = command.ExecuteReader())
                    {
                        int rows = 0;
                        while (reader.Read())
                        {
                            string ip = ReadString(reader, "DisplayIP").Trim();
                            string hsr = ReadString(reader, "HSR").Trim();

                            if (ip.Length > 0 && hsr.Length > 0 && hsr != "ALLOK")
                            { 
                                // No display IP in the columns: the same data is in the stored JSON (DisplayList).
                                string json = ReadString(reader, "Json");
                                int start = json.IndexOf("\"DisplayList\"", StringComparison.OrdinalIgnoreCase);
                                if (start >= 0)
                                {
                                    foreach (System.Text.RegularExpressions.Match obj in Regex.Matches(json.Substring(start), @"\{[^{}]*\}"))
                                    {
                                        string jIp = JsonText(obj.Value, "IP");
                                        string jHsr = JsonText(obj.Value, "HSR");
                                        if (jIp.Length > 0 && jHsr.Length > 0 && !latest.ContainsKey(jIp))
                                            latest[jIp] = new HsrEntry { DisplayIp = jIp, Hsr = jHsr };
                                    }
                                }
                            }

                            // Rows are newest first and only the newest entry per display counts: stop early
                            // instead of pulling the whole log history over the network.
                            if (++rows >= HsrMaxRows)
                            {
                                command.Cancel();
                                break;
                            }
                        }
                    }
                }
            }

            return latest.Values.ToList();
        }

        private static string JsonText(string flatObject, string key)
        {
            var m = Regex.Match(flatObject, "\"" + key + "\"\\s*:\\s*\"([^\"]*)\"", RegexOptions.IgnoreCase);
            return m.Success ? m.Groups[1].Value.Trim() : string.Empty;
        }

        // Turns the HSR strings into module rectangles in LED coordinates (what gets crossed out) plus a summary.
        private static void BuildHsrFaults(List<HsrEntry> entries, out Rectangle[] rects, out string summary)
        {
            var found = new HashSet<Rectangle>();
            int shorts = 0, opens = 0, lineErrors = 0;
            var other = new List<string>();

            // Fallback board order when BoardDisplayIps is empty: display IPs sorted numerically.
            List<string> byIp = entries
                .Select(e => e.DisplayIp)
                .OrderBy(ip => string.Join(".", ip.Split('.').Select(o => o.PadLeft(3, '0'))))
                .ToList();

            foreach (HsrEntry entry in entries)
            {
                int board = BoardDisplayIps.Length > 0
                    ? Array.FindIndex(BoardDisplayIps, x => string.Equals(x, entry.DisplayIp, StringComparison.OrdinalIgnoreCase))
                    : byIp.IndexOf(entry.DisplayIp);
                if (board < 0 || board >= BoardCount)
                    continue; // not one of this matrix's boards

                foreach (string raw in entry.Hsr.Split('#'))
                {
                    string token = raw.Trim();
                    if (token.Length == 0 || token.Equals("All OK", StringComparison.OrdinalIgnoreCase))
                        continue;

                    var m = HsrTokenRx.Match(token);
                    int line;
                    if (!m.Success || !int.TryParse(m.Groups[2].Value, out line))
                    {
                        other.Add(token); // e.g. E-CFG: reported, but not tied to a place on the matrix
                        continue;
                    }

                    char kind = char.ToUpperInvariant(m.Groups[1].Value[0]);
                    int y = (line - 1) * ModuleHeight;
                    if (line < 1 || y >= PreviewHeight)
                        continue;

                    Rectangle rect;
                    int col;
                    if (kind == 'E' || !m.Groups[4].Success || !int.TryParse(m.Groups[4].Value, out col))
                    {
                        // Module / panel error, or no position given: the whole line of this board.
                        rect = new Rectangle(board * BoardWidth, y, BoardWidth, ModuleHeight);
                    }
                    else if (HsrMarkExactLed)
                    {
                        // The exact LED: <line> picks the band, <row> the LED row inside it, <col> the LED column of the board.
                        int ledRow = 1;
                        int parsedRow;
                        if (m.Groups[3].Success && int.TryParse(m.Groups[3].Value, out parsedRow))
                            ledRow = parsedRow;

                        int ledX = board * BoardWidth + Math.Min(BoardWidth - 1, Math.Max(0, col - 1));
                        int ledY = y + Math.Min(ModuleHeight - 1, Math.Max(0, ledRow - 1));
                        rect = new Rectangle(ledX, ledY, 1, 1);
                    }
                    else
                    {
                        // The module that contains this column (normally the module's first column).
                        int inBoard = Math.Min(BoardWidth - 1, Math.Max(0, col - 1));
                        rect = new Rectangle(board * BoardWidth + inBoard / ModuleWidth * ModuleWidth, y, ModuleWidth, ModuleHeight);
                    }

                    rect.Width = Math.Min(rect.Width, PreviewWidth - rect.X);
                    found.Add(rect);
                    if (kind == 'S') shorts++;
                    else if (kind == 'O') opens++;
                    else lineErrors++;
                }
            }

            rects = found.ToArray();

            if (entries.Count == 0)
            {
                summary = "  |  HSR: no data";
                return;
            }

            var parts = new List<string>();
            if (shorts > 0) parts.Add(shorts + " short");
            if (opens > 0) parts.Add(opens + " open");
            if (lineErrors > 0) parts.Add(lineErrors + " line error");
            parts.AddRange(other);
            summary = "  |  HSR: " + (parts.Count == 0 ? "All OK" : string.Join(", ", parts));
        }

        private static PlaylistLoadResult LoadPlaylistFromDatabase()
        {
            var result = new PlaylistLoadResult();

            using (var connection = new SqlConnection(Config._dbSelfConnection))
            {
                connection.Open();
                using (var command = new SqlCommand("dbo.usp_GetAVDModule", connection))
                {
                    command.CommandType = CommandType.StoredProcedure;
                    command.CommandTimeout = 30;

                    using (SqlDataReader reader = command.ExecuteReader())
                    {
                        // Result set 1: active AVDB board count and board information.
                        while (reader.Read())
                        {
                            int ordinal = reader.GetOrdinal("TotalActiveAVDBoards");
                            if (!reader.IsDBNull(ordinal))
                                result.ActiveBoardCount = Convert.ToInt32(reader.GetValue(ordinal));
                        }

                        // Result set 2: ordered media rows returned by the procedure.
                        if (reader.NextResult())
                        {
                            while (reader.Read())
                            {
                                result.Items.Add(new PlaylistMediaItem
                                {
                                    PlaylistID = ReadInt(reader, "PlaylistID"),
                                    PlaylistName = ReadString(reader, "PlaylistName"),
                                    ItemID = ReadInt(reader, "ItemID"),
                                    AdvType = ReadString(reader, "AdvType"),
                                    FilePath = ReadString(reader, "FilePath"),
                                    PlayDuration = ReadInt(reader, "PlayDuration"),
                                    MessageEnglish = ReadString(reader, "MessageEnglish"),
                                    MessageHindi = ReadString(reader, "MessageHindi"),
                                    MessageRegional = ReadString(reader, "MessageRegional")
                                });
                            }
                        }
                    }
                }
            }

            return result;
        }

        private static int ReadInt(IDataRecord record, string column)
        {
            int ordinal = record.GetOrdinal(column);
            if (record.IsDBNull(ordinal)) return 0;
            return Convert.ToInt32(record.GetValue(ordinal));
        }

        private static string ReadString(IDataRecord record, string column)
        {
            int ordinal = record.GetOrdinal(column);
            return record.IsDBNull(ordinal) ? string.Empty :
                Convert.ToString(record.GetValue(ordinal)) ?? string.Empty;
        }

        private static string BuildPlaylistSignature(IEnumerable<PlaylistMediaItem> items)
        {
            return string.Join("||", items.Select(x =>
                x.PlaylistID + "|" + x.ItemID + "|" + x.AdvType + "|" +
                x.FilePath + "|" + x.PlayDuration + "|" + x.MessageEnglish + "|" +
                x.MessageHindi + "|" + x.MessageRegional));
        }

        private void PlaylistWorker(PlaylistMediaItem[] items, CancellationToken token)
        {
            if (items == null || items.Length == 0)
                return;

            int index = 0;
            while (!token.IsCancellationRequested)
            {
                PlaylistMediaItem item = items[index];
                index = (index + 1) % items.Length;

                // TRAININFO is drawn from the database and has no media file: it is handled BEFORE the file check
                // and never goes to PlaybackWorker / PlayImage / PlayVideo.
                if (TrainInfoText.IsTrainInfoType(item.AdvType))
                {
                    PostStatus("Playing train information | Item " + item.ItemID + " | Playlist " + item.PlaylistName, token);
                    string messageEnglish, messageHindi, messageRegional;
                    GetPlaylistMessages(items, out messageEnglish, out messageHindi, out messageRegional);
                    PlayTrainInfo(token, messageEnglish, messageHindi, messageRegional);
                    continue;
                }

                if (IsPlaylistMessage(item))
                    continue; // message content is shown in the reserved ticker row during TRAININFO

                string path = ResolveMediaPath(item.FilePath);
                if (string.IsNullOrWhiteSpace(path) || !File.Exists(path))
                {
                    PostStatus("Playlist item " + item.ItemID + " file not found: " +
                        (item.FilePath ?? string.Empty), token);
                    token.WaitHandle.WaitOne(1000);
                    continue;
                }

                int duration = Math.Max(1, item.PlayDuration);
                bool isImage = IsImageType(item.AdvType, path);

                PostStatus("Playing " + (isImage ? "image" : "video") + ": " +
                    Path.GetFileName(path) + " | " + duration + " sec | Item " +
                    item.ItemID + " | Playlist " + item.PlaylistName, token);

                if (isImage)
                {
                    PlaybackWorker(path, true, duration, token);
                }
                else
                {
                    // Videos loop for exactly PlayDuration seconds (counted from the moment the clip is
                    // ready, so loading time does not eat into it), then the playlist advances.
                    PlaybackWorker(path, false, duration, token);
                }
            }
        }

        private static bool IsPlaylistMessage(PlaylistMediaItem item)
        {
            return item != null && string.Equals((item.AdvType ?? string.Empty).Trim(),
                "MESSAGE", StringComparison.OrdinalIgnoreCase);
        }

        private static void GetPlaylistMessages(PlaylistMediaItem[] items,
            out string english, out string hindi, out string regional)
        {
            english = hindi = regional = string.Empty;
            if (items == null) return;

            // Prefer an explicit MESSAGE playlist item. If the message columns are attached to
            // another playlist row, use the first row that contains any message text.
            PlaylistMediaItem source = items.FirstOrDefault(x => IsPlaylistMessage(x) &&
                HasAnyMessage(x));
            if (source == null)
                source = items.FirstOrDefault(HasAnyMessage);

            if (source != null)
            {
                english = source.MessageEnglish ?? string.Empty;
                hindi = source.MessageHindi ?? string.Empty;
                regional = source.MessageRegional ?? string.Empty;
            }
        }

        private static bool HasAnyMessage(PlaylistMediaItem item)
        {
            return item != null &&
                (!string.IsNullOrWhiteSpace(item.MessageEnglish) ||
                 !string.IsNullOrWhiteSpace(item.MessageHindi) ||
                 !string.IsNullOrWhiteSpace(item.MessageRegional));
        }

        // TRAININFO has no media file: the table is drawn from the database by the shared TrainInfoPlayer and shown through
        // the same _preview.Present() path as images and videos. Returns when the item is finished (every configured
        // language has been shown for its PTO), so the playlist worker continues with the next item.
        private void PlayTrainInfo(CancellationToken token, string messageEnglish, string messageHindi, string messageRegional)
        {
            try
            {
                if (_trainInfoPlayer == null)
                {
                    _trainInfoPlayer = new TrainInfoPlayer(PreviewWidth, PreviewHeight, TrainInfoRowHeight,
                        frame => _preview.Present(frame), _playbackResume, PostStatus);
                }

                _trainInfoPlayer.Play(token, messageEnglish, messageHindi, messageRegional);
            }
            catch (OperationCanceledException)
            {
                // Playlist refresh / stop / dispose: leave cleanly, the updated playlist starts next.
            }
            catch (Exception ex)
            {
                PostStatus("TRAININFO error: " + ex.Message, token);
                token.WaitHandle.WaitOne(3000); // a failing item must never spin; the playlist moves on afterwards
            }
        }

        private void DisposeTrainInfoPlayer()
        {
            TrainInfoPlayer player = _trainInfoPlayer;
            _trainInfoPlayer = null;
            if (player != null)
                player.Dispose();
        }

        private static bool IsImageType(string advType, string path)
        {
            string type = (advType ?? string.Empty).Trim();
            if (type.Equals("IMAGE", StringComparison.OrdinalIgnoreCase) ||
                type.Equals("IMG", StringComparison.OrdinalIgnoreCase) ||
                type.Equals("PHOTO", StringComparison.OrdinalIgnoreCase))
                return true;

            string ext = Path.GetExtension(path);
            return ext.Equals(".jpg", StringComparison.OrdinalIgnoreCase) ||
                   ext.Equals(".jpeg", StringComparison.OrdinalIgnoreCase) ||
                   ext.Equals(".png", StringComparison.OrdinalIgnoreCase) ||
                   ext.Equals(".bmp", StringComparison.OrdinalIgnoreCase) ||
                   ext.Equals(".tif", StringComparison.OrdinalIgnoreCase) ||
                   ext.Equals(".tiff", StringComparison.OrdinalIgnoreCase) ||
                   ext.Equals(".gif", StringComparison.OrdinalIgnoreCase);
        }

        private static string ResolveMediaPath(string filePath)
        {
            if (string.IsNullOrWhiteSpace(filePath))
                return string.Empty;

            string cleaned = filePath.Trim().Trim('"');
            if (Path.IsPathRooted(cleaned))
                return cleaned;

            return Path.GetFullPath(Path.Combine(AppDomain.CurrentDomain.BaseDirectory, cleaned));
        }

        private async Task StopPlaylistAsync()
        {
            CancellationTokenSource cancellation = _playbackCancellation;
            Task playback = _playbackTask;
            _playbackCancellation = null;
            _playbackTask = null;

            if (cancellation != null)
            {
                cancellation.Cancel();
                if (playback != null)
                {
                    try { await playback; }
                    catch (OperationCanceledException) { }
                    catch (Exception) { }
                }
                cancellation.Dispose();
            }
        }

        private void ClearPreview()
        {
            using (var blank = new Mat(160, 384, MatType.CV_8UC3, Scalar.All(0)))
                _preview.Present(blank);
        }

        // ------------------------------------------------------------------------------------
        // Playback pipeline
        // ------------------------------------------------------------------------------------

        private static VideoCapture OpenCapture(string path)
        {
            // FFmpeg is the most reliable/fastest file decoder in OpenCvSharp; fall back to the default backend.
            var capture = new VideoCapture(path, VideoCaptureAPIs.FFMPEG);
            if (capture.IsOpened()) return capture;
            capture.Dispose();

            capture = new VideoCapture(path);
            if (capture.IsOpened()) return capture;
            capture.Dispose();
            return null;
        }

        private void PlaybackWorker(string videoPath, bool isImage, int durationSeconds, CancellationToken token)
        {
            // Still images are rendered once and held for their playlist duration.
            TimeBeginPeriod(1);
            try
            {
                if (isImage)
                {
                    PlayImage(videoPath, durationSeconds, token);
                    return;
                }

                PlayVideo(videoPath, durationSeconds, token);
            }
            catch (OperationCanceledException)
            {
                // Normal when the user stops playback or selects another video.
            }
            catch (Exception ex)
            {
                PostStatus("Video playback error: " + ex.Message, token);
            }
            finally
            {
                TimeEndPeriod(1);
            }
        }

        // The preview canvas is only 384 x 160, so a whole clip fits in RAM at that size (184 KB per frame).
        // The clip is decoded ONCE, then played from memory: no decoding, scaling or file seek happens while
        // it is on screen, so nothing can make it stutter and the loop point is seamless.
        // Clips too big for the budget fall back to the streaming pipeline (StreamVideo).
        private void PlayVideo(string videoPath, int durationSeconds, CancellationToken token)
        {
            string name = Path.GetFileName(videoPath);
            bool useStreaming;
            ClipCache clip = GetOrBuildClip(videoPath, (VideoFitMode)_fitMode, token, out useStreaming);
            if (token.IsCancellationRequested)
                return;

            // The PlayDuration countdown starts only now, so loading time does not eat into it.
            using (var itemCts = CancellationTokenSource.CreateLinkedTokenSource(token))
            {
                itemCts.CancelAfter(TimeSpan.FromSeconds(Math.Max(1, durationSeconds)));
                CancellationToken itemToken = itemCts.Token;

                while (!itemToken.IsCancellationRequested)
                {
                    if (clip == null)
                    {
                        StreamVideo(videoPath, itemToken);
                        break;
                    }

                    bool scalingChanged = PlayFromCache(clip, name, itemToken);
                    if (!scalingChanged)
                        break;

                    // Scaling mode changed: the cached frames no longer match, decode again for the new mode.
                    clip = GetOrBuildClip(videoPath, (VideoFitMode)_fitMode, itemToken, out useStreaming);
                }
            }
        }

        private ClipCache GetOrBuildClip(string path, VideoFitMode mode, CancellationToken token, out bool useStreaming)
        {
            useStreaming = false;

            long stamp = 0;
            try
            {
                var info = new FileInfo(path);
                stamp = info.LastWriteTimeUtc.Ticks ^ info.Length;
            }
            catch (Exception) { }

            lock (_clipCaches)
            {
                for (int i = 0; i < _clipCaches.Count; i++)
                {
                    ClipCache c = _clipCaches[i];
                    if (c.Stamp == stamp && c.FitMode == (int)mode &&
                        string.Equals(c.FilePath, path, StringComparison.OrdinalIgnoreCase))
                    {
                        _clipCaches.RemoveAt(i);
                        _clipCaches.Add(c); // most recently used goes last
                        return c;
                    }
                }
            }

            ClipCache built = BuildClipCache(path, mode, stamp, token, out useStreaming);
            if (built == null)
                return null;

            lock (_clipCaches)
            {
                long total = built.Bytes;
                foreach (ClipCache c in _clipCaches) total += c.Bytes;

                // Evict least recently used clips (front of the list) until everything fits the budget.
                while (total > ClipCacheBudgetBytes && _clipCaches.Count > 0)
                {
                    ClipCache oldest = _clipCaches[0];
                    _clipCaches.RemoveAt(0);
                    total -= oldest.Bytes;
                    oldest.Dispose();
                }
                _clipCaches.Add(built);
            }
            return built;
        }

        private void DisposeClipCaches()
        {
            lock (_clipCaches)
            {
                foreach (ClipCache c in _clipCaches) c.Dispose();
                _clipCaches.Clear();
            }
        }

        // Decodes a whole clip into RAM at LED-canvas size. Returns null when cancelled, or when the clip
        // should be streamed instead (too large for the budget, or the cache could not be built).
        private ClipCache BuildClipCache(string path, VideoFitMode mode, long stamp,
            CancellationToken token, out bool useStreaming)
        {
            useStreaming = false;
            ClipCache cache = null;
            bool success = false;

            try
            {
                using (VideoCapture capture = OpenCapture(path))
                {
                    if (capture == null)
                    {
                        PostStatus("OpenCV could not decode this video. Check the file codec.", token);
                        return null;
                    }

                    double fps = capture.Get(VideoCaptureProperties.Fps);
                    if (fps <= 0 || double.IsNaN(fps) || double.IsInfinity(fps))
                        fps = 25.0;
                    int step = fps > MaxDisplayFps + 2 ? (int)Math.Round(fps / MaxDisplayFps) : 1;

                    double reported = capture.Get(VideoCaptureProperties.FrameCount);
                    long expected = (reported > 0 && !double.IsNaN(reported) && !double.IsInfinity(reported))
                        ? (long)reported / step : 0;
                    if (expected * FrameBytes > ClipCacheBudgetBytes)
                    {
                        useStreaming = true;
                        return null;
                    }

                    cache = new ClipCache
                    {
                        FilePath = path,
                        Stamp = stamp,
                        FitMode = (int)mode,
                        SourceFps = fps,
                        PresentMs = 1000.0 * step / fps
                    };

                    string name = Path.GetFileName(path);
                    var progress = Stopwatch.StartNew();
                    long index = 0;

                    using (var raw = new Mat())
                    {
                        while (!token.IsCancellationRequested && capture.Grab())
                        {
                            if ((index++ % step) != 0)
                                continue;
                            if (!capture.Retrieve(raw) || raw.Empty())
                                continue;

                            Mat led = new Mat();
                            try
                            {
                                ToLedCanvas(raw, led, mode);
                                cache.Frames.Add(led);
                                led = null;
                            }
                            finally
                            {
                                if (led != null)
                                    led.Dispose();
                            }

                            if (cache.Bytes > ClipCacheBudgetBytes)
                            {
                                useStreaming = true;
                                return null;
                            }

                            if (progress.ElapsedMilliseconds >= 300)
                            {
                                progress.Restart();
                                PostStatus("Loading " + name + " into memory: " + cache.Frames.Count +
                                    (expected > 0 ? " / " + expected : string.Empty) + " frames", token);
                            }
                        }
                    }

                    if (token.IsCancellationRequested)
                        return null;

                    if (cache.Frames.Count == 0)
                    {
                        useStreaming = true; // the streaming path reports the decode problem
                        return null;
                    }

                    success = true;
                    return cache;
                }
            }
            catch (Exception)
            {
                // Out of memory or a decoder error: play it through the streaming pipeline instead.
                useStreaming = true;
                return null;
            }
            finally
            {
                if (!success && cache != null)
                    cache.Dispose();
            }
        }

        // Plays a fully decoded clip from RAM on one clock. Returns true when the Scaling mode was changed
        // (the cached frames no longer match and must be rebuilt), false when playback simply ended.
        private bool PlayFromCache(ClipCache clip, string name, CancellationToken token)
        {
            Thread.CurrentThread.Priority = ThreadPriority.AboveNormal; // dedicated thread, dies with playback

            List<Mat> frames = clip.Frames;
            double presentMs = clip.PresentMs;
            var clock = Stopwatch.StartNew();
            double nextAt = 0;
            int index = 0;
            long shown = 0, dropped = 0, shownAtLastStat = 0;
            double lastStatAt = 0, lastShownAt = -1, gapMax = 0;

            while (!token.IsCancellationRequested)
            {
                if (clip.FitMode != _fitMode)
                    return true;

                if (!_playbackResume.IsSet)
                {
                    _playbackResume.Wait(token);
                    nextAt = clock.Elapsed.TotalMilliseconds; // do not "catch up" for the time spent paused
                    lastStatAt = nextAt;
                    shownAtLastStat = shown;
                    lastShownAt = -1;
                    continue;
                }

                double now = clock.Elapsed.TotalMilliseconds;
                if (now - nextAt > 500 || (!SkipLateFrames && now - nextAt > presentMs))
                {
                    // Long stall, or running late with skipping disabled: restart the timeline from now.
                    // Every frame is still shown in order; playback just runs a little slower while overloaded.
                    nextAt = now;
                }
                else if (SkipLateFrames && now - nextAt > presentMs)
                {
                    // Behind schedule: skip the frames we have no time for, so the picture stays on the clock.
                    int late = (int)((now - nextAt) / presentMs);
                    index = (index + late) % frames.Count;
                    nextAt += late * presentMs;
                    dropped += late;
                }

                WaitUntil(clock, nextAt, token);
                if (token.IsCancellationRequested) break;

                _preview.Present(frames[index]);
                shown++;
                index = (index + 1) % frames.Count; // wraps with no seek: seamless loop
                nextAt += presentMs;

                double after = clock.Elapsed.TotalMilliseconds;
                if (lastShownAt >= 0 && after - lastShownAt > gapMax) gapMax = after - lastShownAt;
                lastShownAt = after;

                if (after - lastStatAt >= 1000)
                {
                    double shownFps = (shown - shownAtLastStat) * 1000.0 / (after - lastStatAt);
                    PostStatus(PerfText("RAM", name, shownFps, clip.SourceFps, dropped, gapMax,
                        "  |  " + frames.Count + " frames cached"), token);
                    gapMax = 0;
                    lastStatAt = after;
                    shownAtLastStat = shown;
                }
            }
            return false;
        }

        // Fallback for clips too large to cache: decode on one thread, present on another.
        private void StreamVideo(string videoPath, CancellationToken token)
        {
            using (VideoCapture capture = OpenCapture(videoPath))
            {
                if (capture == null)
                {
                    PostStatus("OpenCV could not decode this video. Check the file codec.", token);
                    return;
                }

                double fps = capture.Get(VideoCaptureProperties.Fps);
                if (fps <= 0 || double.IsNaN(fps) || double.IsInfinity(fps))
                    fps = 25.0;

                // 50/60 fps sources are decimated to ~30 fps: every frame is still decoded, but only
                // every Nth is scaled/rendered.
                int step = fps > MaxDisplayFps + 2 ? (int)Math.Round(fps / MaxDisplayFps) : 1;
                double presentMs = 1000.0 * step / fps;
                string name = Path.GetFileName(videoPath);

                using (var decoderCts = CancellationTokenSource.CreateLinkedTokenSource(token))
                using (var queue = new BlockingCollection<Mat>(QueueDepth))
                {
                    Task decoder = Task.Factory.StartNew(
                        () => DecodeLoop(capture, queue, step, decoderCts.Token, token),
                        TaskCreationOptions.LongRunning);
                    try
                    {
                        PresentLoop(queue, presentMs, fps, name, token);
                    }
                    finally
                    {
                        // The decoder owns 'capture' while it runs: stop it before the capture is disposed.
                        decoderCts.Cancel();
                        try { decoder.Wait(); } catch (AggregateException) { }
                        Mat leftover;
                        while (queue.TryTake(out leftover)) leftover.Dispose();
                    }
                }
            }
        }

        // One status line that shows WHICH stage is slow: gap max (worst time between two shown frames),
        // render / paint avg and peak, UI lag, and "on screen" = frames that really reached the window per second.
        // If "on screen" is lower than the fps shown, frames are being lost between the presenter and the screen.
        private string PerfText(string mode, string name, double shownFps, double sourceFps, long dropped,
            double gapMax, string extra)
        {
            double renderPeak, paintPeak, uiLagPeak;
            long onScreen;
            _preview.TakePeaks(out renderPeak, out paintPeak, out uiLagPeak, out onScreen);
            return "Playing (" + mode + "): " + name + "  |  " + shownFps.ToString("0.0") + " fps (src " +
                sourceFps.ToString("0.0") + ")  |  on screen " + onScreen + " fps  |  dropped " + dropped +
                "  |  gap max " + gapMax.ToString("0") + " ms" +
                "  |  render " + _preview.RenderMs.ToString("0.0") + "/" + renderPeak.ToString("0") + " ms" +
                "  |  paint " + _preview.PaintMs.ToString("0.0") + "/" + paintPeak.ToString("0") + " ms" +
                "  |  UI lag " + uiLagPeak.ToString("0") + " ms" +
                (Environment.Is64BitProcess ? "  |  x64" : "  |  x86") +
                (SystemInformation.TerminalServerSession ? "  |  REMOTE DESKTOP" : string.Empty) + _hsrSummary + extra;
        }

        private void PlayImage(string imagePath, int durationSeconds, CancellationToken token)
        {
            using (Mat image = Cv2.ImRead(imagePath, ImreadModes.Color))
            using (Mat ledCanvas = new Mat())
            {
                if (image.Empty())
                {
                    PostStatus("Could not load image: " + Path.GetFileName(imagePath), token);
                    return;
                }

                ToLedCanvas(image, ledCanvas, (VideoFitMode)_fitMode);
                _preview.Present(ledCanvas);
                PostStatus("Displaying image: " + Path.GetFileName(imagePath) +
                    "   |   Hold: " + durationSeconds + " sec", token);

                // Count only active playback time. Pausing does not consume the image duration.
                double remainingMs = Math.Max(1, durationSeconds) * 1000.0;
                var interval = Stopwatch.StartNew();
                while (remainingMs > 0 && !token.IsCancellationRequested)
                {
                    if (!_playbackResume.IsSet)
                    {
                        _playbackResume.Wait(token);
                        interval.Restart();
                        continue;
                    }

                    token.WaitHandle.WaitOne(25);
                    if (_playbackResume.IsSet)
                        remainingMs -= interval.Elapsed.TotalMilliseconds;
                    interval.Restart();
                }
            }
        }

        // Stage 1: decode + scale to the 384x160 LED canvas and push into the bounded queue.
        // The decoder is deliberately NOT paced. It runs as fast as it can until the queue is full,
        // then blocks in queue.Add (back-pressure). Being a few frames ahead of the presenter is what
        // absorbs decode spikes (keyframes, the loop seek, disk hiccups). Only the presenter owns timing.
        private void DecodeLoop(VideoCapture capture, BlockingCollection<Mat> queue, int step,
            CancellationToken decoderToken, CancellationToken statusToken)
        {
            try
            {
                using (var raw = new Mat())
                {
                    long index = 0;
                    var decodeWatch = Stopwatch.StartNew();

                    while (!decoderToken.IsCancellationRequested)
                    {
                        decodeWatch.Restart();

                        if (!capture.Grab())
                        {
                            // End of file: loop. The queue is already full of frames, so the seek is
                            // hidden from the viewer instead of showing up as a freeze.
                            capture.Set(VideoCaptureProperties.PosFrames, 0);
                            index = 0;

                            if (!capture.Grab())
                            {
                                PostStatus("Playback stopped: no frame could be read.", statusToken);
                                break;
                            }
                        }

                        // Frames that will not be shown (50/60 fps decimation) are only decoded, never converted.
                        if ((index++ % step) != 0)
                            continue;

                        if (!capture.Retrieve(raw) || raw.Empty())
                            continue;

                        Mat led = new Mat();
                        try
                        {
                            ToLedCanvas(raw, led, (VideoFitMode)_fitMode);
                            _decodeMsAvg = _decodeMsAvg * 0.9 +
                                decodeWatch.Elapsed.TotalMilliseconds * 0.1;

                            // Blocks while the queue is full: this is the only throttle the decoder needs.
                            queue.Add(led, decoderToken);
                            led = null;
                        }
                        finally
                        {
                            if (led != null)
                                led.Dispose();
                        }
                    }
                }
            }
            catch (OperationCanceledException) { }
            catch (Exception ex)
            {
                PostStatus("Video decode error: " + ex.Message, statusToken);
            }
            finally
            {
                queue.CompleteAdding();
            }
        }

        // Stage 2: the single clock. Pre-rolls the queue, paces frames, drops late frames, renders the LED dots.
        private void PresentLoop(BlockingCollection<Mat> queue, double presentMs, double sourceFps,
            string name, CancellationToken token)
        {
            Thread.CurrentThread.Priority = ThreadPriority.AboveNormal; // dedicated thread, dies with playback

            // Pre-roll: let the decoder get ahead before the clock starts, so playback starts smooth.
            var preroll = Stopwatch.StartNew();
            while (queue.Count < PrebufferFrames && !queue.IsAddingCompleted &&
                   preroll.ElapsedMilliseconds < 1500 && !token.IsCancellationRequested)
                token.WaitHandle.WaitOne(5);

            var clock = Stopwatch.StartNew();
            double nextAt = 0;
            long shown = 0, dropped = 0, shownAtLastStat = 0;
            double lastStatAt = 0, lastShownAt = -1, gapMax = 0;

            while (!token.IsCancellationRequested)
            {
                if (!_playbackResume.IsSet)
                {
                    _playbackResume.Wait(token);
                    nextAt = clock.Elapsed.TotalMilliseconds; // do not "catch up" for the time spent paused
                    lastStatAt = nextAt;
                    shownAtLastStat = shown;
                    lastShownAt = -1;
                    continue;
                }

                // Take the next frame; remember if the decoder had not produced it yet (underrun).
                bool underrun = false;
                Mat led;
                if (!queue.TryTake(out led))
                {
                    underrun = true;
                    if (!queue.TryTake(out led, 40, token))
                    {
                        if (queue.IsCompleted) break;
                        continue;
                    }
                }

                double now = clock.Elapsed.TotalMilliseconds;

                // After an underrun or a long stall, restart the timeline instead of bursting frames.
                // With skipping disabled, also restart it whenever we are more than a frame late.
                if ((underrun && now > nextAt) || now - nextAt > 500 || (!SkipLateFrames && now - nextAt > presentMs))
                    nextAt = now;

                // More than one frame behind schedule and a newer frame is ready: drop this one so the
                // picture stays in time with the clock instead of slowly falling behind (slow motion).
                if (SkipLateFrames && !underrun && now - nextAt > presentMs && queue.Count > 0)
                {
                    led.Dispose();
                    dropped++;
                    nextAt += presentMs;
                    continue;
                }

                try
                {
                    WaitUntil(clock, nextAt, token);
                    if (token.IsCancellationRequested) break;

                    _preview.Present(led);
                    shown++;
                }
                finally
                {
                    led.Dispose();
                }

                nextAt += presentMs;
                double after = clock.Elapsed.TotalMilliseconds;
                if (lastShownAt >= 0 && after - lastShownAt > gapMax) gapMax = after - lastShownAt;
                lastShownAt = after;

                if (after - lastStatAt >= 1000)
                {
                    double shownFps = (shown - shownAtLastStat) * 1000.0 / (after - lastStatAt);
                    PostStatus(PerfText("streaming", name, shownFps, sourceFps, dropped, gapMax,
                        "  |  decode " + _decodeMsAvg.ToString("0.0") + " ms  |  buffer " + queue.Count + "/" + QueueDepth), token);
                    gapMax = 0;
                    lastStatAt = after;
                    shownAtLastStat = shown;
                }
            }
        }

        // Sleep for most of the wait, then spin the last ~2 ms for accurate frame timing.
        private static void WaitUntil(Stopwatch clock, double targetMs, CancellationToken token)
        {
            while (!token.IsCancellationRequested)
            {
                double remaining = targetMs - clock.Elapsed.TotalMilliseconds;
                if (remaining <= 0) return;
                if (remaining > 3) token.WaitHandle.WaitOne((int)(remaining - 2));
                else Thread.SpinWait(100);
            }
        }

        private static InterpolationFlags PickInterpolation(int srcW, int srcH, int dstW, int dstH)
        {
            if (dstW <= srcW && dstH <= srcH) return InterpolationFlags.Area;   // shrinking: no aliasing
            if (dstW >= srcW && dstH >= srcH) return InterpolationFlags.Cubic;  // enlarging: smooth, not blocky
            return InterpolationFlags.Linear;
        }

        /// <summary>Maps one source frame onto the physical 384 x 160 LED canvas (BGR, 8-bit).</summary>
        private static void ToLedCanvas(Mat src, Mat dst, VideoFitMode mode)
        {
            Mat bgr = src;
            Mat converted = null;
            try
            {
                if (src.Channels() == 4)
                {
                    converted = new Mat();
                    Cv2.CvtColor(src, converted, ColorConversionCodes.BGRA2BGR);
                    bgr = converted;
                }
                else if (src.Channels() == 1)
                {
                    converted = new Mat();
                    Cv2.CvtColor(src, converted, ColorConversionCodes.GRAY2BGR);
                    bgr = converted;
                }
                else if (src.Channels() != 3)
                {
                    throw new InvalidOperationException("Unsupported video frame pixel format: " + src.Channels() + " channels.");
                }

                dst.Create(PreviewHeight, PreviewWidth, MatType.CV_8UC3);
                int sw = bgr.Width, sh = bgr.Height;

                if (mode == VideoFitMode.Fit)
                {
                    double scale = Math.Min((double)PreviewWidth / sw, (double)PreviewHeight / sh);
                    int nw = Math.Max(1, Math.Min(PreviewWidth, (int)Math.Round(sw * scale)));
                    int nh = Math.Max(1, Math.Min(PreviewHeight, (int)Math.Round(sh * scale)));
                    dst.SetTo(Scalar.All(0));
                    using (var roi = new Mat(dst, new CvRect((PreviewWidth - nw) / 2, (PreviewHeight - nh) / 2, nw, nh)))
                        Cv2.Resize(bgr, roi, new CvSize(nw, nh), 0, 0, PickInterpolation(sw, sh, nw, nh));
                }
                else if (mode == VideoFitMode.Fill)
                {
                    double targetAspect = (double)PreviewWidth / PreviewHeight;
                    int cw = sw, ch = sh;
                    if ((double)sw / sh > targetAspect) cw = (int)Math.Round(sh * targetAspect);
                    else ch = (int)Math.Round(sw / targetAspect);
                    cw = Math.Max(1, Math.Min(sw, cw));
                    ch = Math.Max(1, Math.Min(sh, ch));
                    using (var crop = new Mat(bgr, new CvRect((sw - cw) / 2, (sh - ch) / 2, cw, ch)))
                        Cv2.Resize(crop, dst, new CvSize(PreviewWidth, PreviewHeight), 0, 0,
                            PickInterpolation(cw, ch, PreviewWidth, PreviewHeight));
                }
                else
                {
                    Cv2.Resize(bgr, dst, new CvSize(PreviewWidth, PreviewHeight), 0, 0,
                        PickInterpolation(sw, sh, PreviewWidth, PreviewHeight));
                }
            }
            finally
            {
                if (converted != null) converted.Dispose();
            }
        }

        private void PostStatus(string message, CancellationToken token)
        {
            if (token.IsCancellationRequested || IsDisposed || !IsHandleCreated)
                return;

            try
            {
                BeginInvoke((Action)(() =>
                {
                    if (!IsDisposed && !token.IsCancellationRequested)
                        _status.Text = message;
                }));
            }
            catch (InvalidOperationException) { }
        }

        private static Button MakeButton(string text, Color backColor)
        {
            var button = new Button { Text = text, AutoSize = true, FlatStyle = FlatStyle.Flat, BackColor = backColor, ForeColor = Color.White, Padding = new Padding(10, 4, 10, 4), Height = 34 };
            button.FlatAppearance.BorderSize = 0;
            return button;
        }

        private static void StyleButton(Button button)
        {
            button.AutoSize = true;
            button.FlatStyle = FlatStyle.Flat;
            button.BackColor = Color.FromArgb(65, 80, 100);
            button.ForeColor = Color.White;
            button.Padding = new Padding(10, 4, 10, 4);
            button.Height = 34;
            button.FlatAppearance.BorderSize = 0;
        }

        private static Control MakeSpacer(int width)
        {
            return new Panel { Width = width, Height = 1 };
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                _playlistRefreshTimer.Stop();
                _playlistRefreshTimer.Dispose();
                _playbackResume.Set();
                CancellationTokenSource cancellation = _playbackCancellation;
                Task playback = _playbackTask;
                _playbackCancellation = null;
                _playbackTask = null;
                if (cancellation != null)
                {
                    cancellation.Cancel();
                    if (playback != null)
                    {
                        // Do not dispose synchronization objects while the worker may still use them.
                        playback.ContinueWith(_ =>
                        {
                            cancellation.Dispose();
                            _playbackResume.Dispose();
                            DisposeClipCaches();
                            DisposeTrainInfoPlayer();
                        }, TaskScheduler.Default);
                    }
                    else
                    {
                        cancellation.Dispose();
                        _playbackResume.Dispose();
                        DisposeClipCaches();
                        DisposeTrainInfoPlayer();
                    }
                }
                else
                {
                    _playbackResume.Dispose();
                    DisposeClipCaches();
                    DisposeTrainInfoPlayer();
                }
            }
            base.Dispose(disposing);
        }

        // ------------------------------------------------------------------------------------
        // LED matrix renderer
        // ------------------------------------------------------------------------------------

        /// <summary>
        /// Draws the 384 x 160 LED canvas with every LED as a separate dot with a dark gap.
        /// Each LED gets CellSize x CellSize screen pixels. Only the part of the board that is actually
        /// visible in the window is rendered and blitted, so cost depends on the window size, not on the
        /// LED size. The control scrolls when the board is larger than the window.
        /// Rendering happens on the presenter thread into pre-allocated Format32bppPArgb bitmaps.
        /// </summary>
        private sealed class LedFramePreview : ScrollableControl
        {
            // What a bitmap holds, in canvas (LED-board pixel) coordinates.
            private struct FrameInfo
            {
                public int Cell;            // screen px per LED when rendered
                public int CanvasX, CanvasY; // canvas position of the visible region's top-left
                public int SrcX, SrcY;      // offset of that region inside the bitmap
                public int Width, Height;   // size of the visible region
            }

            private readonly object _renderLock = new object(); // serialises rendering (presenter vs. UI)
            private readonly object _frameLock = new object();  // guards front/back swap vs. painting
            // Physical layout behind the preview; the panel grid lines follow these values.
            // AVDB: ONE board of 4 x 5 panels, each panel 96 x 32 LEDs = 384 x 160 LEDs.
            private const int PanelWidth = 96;                              // LEDs per panel, horizontally
            private const int PanelHeight = 32;                             // LEDs per panel, vertically
            private const int PanelColumns = PreviewWidth / PanelWidth;     // 4 panels across
            private const int PanelRows = PreviewHeight / PanelHeight;      // 5 panels down
            private const int PanelColumnsPerBoard = 4;                     // an orange board line every N panel columns (one board: none inside)

            private readonly Pen _panelPen = new Pen(Color.FromArgb(55, 220, 230, 240), 1);

            // HSR: modules reported shorted / open, in LED coordinates. Guarded by _renderLock.
            private Rectangle[] _faultRects = new Rectangle[0];
            private readonly Pen _faultPen = new Pen(Color.FromArgb(255, 235, 30, 30), 3);
            private readonly Pen _faultOutlinePen = new Pen(Color.FromArgb(255, 0, 0, 0), 5);   // dark fringe under the red cross
            private const int FaultMarkMinPx = 7;   // smallest cross for a single LED, so it can be seen at any LED size
            private readonly Pen _boardPen = new Pen(Color.FromArgb(170, 255, 200, 60), 1);

            private Bitmap _front;      // shown by OnPaint
            private Bitmap _back;       // being written by the renderer
            private FrameInfo _frontInfo;
            private Mat _source;        // last 384x160 BGR frame (lets brightness/size/scroll changes re-render while paused)
            private Mat _scaled;        // brightness-scaled copy
            private Mat _small4;        // 384x160 BGRA
            private Mat _mask;          // LED dot mask for the whole canvas at the current cell size
            private int _maskCell;
            private bool _hasSource;
            private bool _disposed;
            private int _repaintQueued;
            private int _rerenderQueued;
            private volatile int _cell = 4;
            private volatile float _brightness = 1.0f;
            private volatile bool _showPanelGrid = true;

            // Scroll offset and client size, written on the UI thread, read by the renderer.
            private volatile int _viewX, _viewY, _viewW, _viewH;

            private double _renderMsAvg;
            private double _paintMsAvg;
            private double _renderMsPeak, _paintMsPeak, _uiLagPeak;
            private long _repaintRequestedAt;

            // Direct drawing: the presenter thread paints every finished frame straight onto the window.
            // Going through the UI message queue coalesces repaint requests, so a busy UI thread silently
            // swallowed frames (it only ever painted the newest one). That looked like a fast slideshow.
            private static readonly bool DirectDraw = true;
            private IntPtr _hwnd = IntPtr.Zero; // cached on the UI thread: the presenter never touches Control properties
            private volatile bool _canDraw;     // window handle exists and the control is really visible
            private long _paintedFrames;        // frames that actually reached the window
            public double RenderMs { get { return _renderMsAvg; } }
            public double PaintMs { get { return _paintMsAvg; } }

            // Worst render / paint time and worst "frame ready -> UI thread starts painting" delay since the last call.
            public void TakePeaks(out double renderPeak, out double paintPeak, out double uiLagPeak, out long paintedFrames)
            {
                renderPeak = _renderMsPeak; paintPeak = _paintMsPeak; uiLagPeak = _uiLagPeak;
                paintedFrames = Interlocked.Exchange(ref _paintedFrames, 0);
                _renderMsPeak = 0; _paintMsPeak = 0; _uiLagPeak = 0;
            }

            public LedFramePreview()
            {
                SetStyle(ControlStyles.UserPaint | ControlStyles.AllPaintingInWmPaint |
                         ControlStyles.OptimizedDoubleBuffer | ControlStyles.ResizeRedraw, true);
                AutoScroll = true;
                BackColor = Color.FromArgb(12, 14, 18);
                MinimumSize = new System.Drawing.Size(400, 180);
                UpdateScrollExtent();
            }

            public float Brightness
            {
                get { return _brightness; }
                set
                {
                    _brightness = Math.Max(0.1f, Math.Min(1.0f, value));
                    RerenderNow();
                }
            }

            public int CellSize
            {
                get { return _cell; }
                set
                {
                    value = Math.Max(1, Math.Min(12, value));
                    if (value == _cell) return;
                    _cell = value;
                    UpdateScrollExtent();
                    SyncView();
                    RerenderNow();
                    Invalidate();
                }
            }

            public bool ShowPanelGrid
            {
                get { return _showPanelGrid; }
                set { _showPanelGrid = value; RerenderNow(); } // the grid is part of the rendered frame
            }

            private void UpdateScrollExtent()
            {
                AutoScrollMinSize = new System.Drawing.Size(PreviewWidth * _cell, PreviewHeight * _cell);
            }

            // UI thread only. Returns true when the visible window of the board changed.
            private bool SyncView()
            {
                int vx = -AutoScrollPosition.X, vy = -AutoScrollPosition.Y;
                int vw = ClientSize.Width, vh = ClientSize.Height;
                bool changed = vx != _viewX || vy != _viewY || vw != _viewW || vh != _viewH;
                _viewX = vx; _viewY = vy; _viewW = vw; _viewH = vh;
                return changed;
            }

            /// <summary>Called from the presenter thread with a 384x160 BGR frame.</summary>
            public void Present(Mat led)
            {
                if (led == null || led.Empty()) return;
                bool drawn = false;
                lock (_renderLock)
                {
                    if (_disposed) return;
                    if (_source == null) _source = new Mat();
                    led.CopyTo(_source);
                    _hasSource = true;
                    RenderLocked();
                    if (DirectDraw) drawn = TryDrawDirect();
                }
                if (!drawn) RequestRepaint(); // fallback: let the UI thread paint it
            }

            // Re-render the last frame (brightness / LED size / scroll / resize while paused or stopped).
            // UI thread: replace the set of crossed-out modules and redraw the current frame with it.
            public void SetFaults(Rectangle[] rects)
            {
                lock (_renderLock)
                {
                    _faultRects = rects ?? new Rectangle[0];
                }
                RerenderNow();
            }

            private void RerenderNow()
            {
                lock (_renderLock)
                {
                    if (_disposed || !_hasSource) return;
                    RenderLocked();
                }
                RequestRepaint();
            }

            protected override void OnHandleCreated(EventArgs e)
            {
                base.OnHandleCreated(e);
                _hwnd = Handle;
                UpdateDrawState();
            }

            protected override void OnHandleDestroyed(EventArgs e)
            {
                _canDraw = false;
                _hwnd = IntPtr.Zero;
                base.OnHandleDestroyed(e);
            }

            protected override void OnVisibleChanged(EventArgs e)
            {
                base.OnVisibleChanged(e);
                UpdateDrawState();
            }

            private void UpdateDrawState()
            {
                _canDraw = IsHandleCreated && Visible && !IsDisposed;
            }

            // Presenter thread: paint the frame RenderLocked just published straight onto the window, in one blit.
            // Returns false when the UI thread should repaint instead (safe fallback, nothing is lost).
            private bool TryDrawDirect()
            {
                if (!_canDraw) return true; // hidden: the next WM_PAINT draws the latest frame
                IntPtr hwnd = _hwnd;
                int viewW = _viewW, viewH = _viewH;
                if (hwnd == IntPtr.Zero || viewW <= 0 || viewH <= 0) return false;

                try
                {
                    var watch = Stopwatch.StartNew();
                    lock (_frameLock)
                    {
                        if (_disposed || _front == null) return true;
                        int cell = _cell;
                        FrameInfo info = _frontInfo;
                        if (info.Cell != cell) return false; // LED size just changed: the UI thread redraws

                        // Board smaller than the window: centre it. Otherwise it is positioned by the scroll offset.
                        int cx = Math.Max(0, (viewW - PreviewWidth * cell) / 2);
                        int cy = Math.Max(0, (viewH - PreviewHeight * cell) / 2);

                        using (Graphics g = Graphics.FromHwnd(hwnd))
                        {
                            g.CompositingMode = CompositingMode.SourceCopy;
                            g.InterpolationMode = InterpolationMode.NearestNeighbor;
                            g.DrawImage(_front,
                                new Rectangle(info.CanvasX - _viewX + cx, info.CanvasY - _viewY + cy, info.Width, info.Height),
                                info.SrcX, info.SrcY, info.Width, info.Height, GraphicsUnit.Pixel);
                        }
                    }

                    double ms = watch.Elapsed.TotalMilliseconds;
                    _paintMsAvg = _paintMsAvg * 0.9 + ms * 0.1;
                    if (ms > _paintMsPeak) _paintMsPeak = ms;
                    Interlocked.Increment(ref _paintedFrames);
                    return true;
                }
                catch (Exception)
                {
                    return false; // window going away or a GDI hiccup: fall back to a normal repaint
                }
            }

            // Panel cards are PanelWidth x PanelHeight LEDs (see the layout constants above).
            // The grid is drawn INTO the rendered frame (positions relative to its top-left LED lx0, ly0), so the
            // whole picture reaches the screen in one blit; lines drawn afterwards would flicker.
            private void DrawGridInto(Bitmap bmp, int cell, int lx0, int ly0, int bw, int bh)
            {
                using (Graphics g = Graphics.FromImage(bmp))
                {
                    for (int x = 1; x < PanelColumns; x++)
                    {
                        int px = (x * PanelWidth - lx0) * cell;
                        if (px < 0 || px > bw) continue;
                        g.DrawLine(x % PanelColumnsPerBoard == 0 ? _boardPen : _panelPen, px, 0, px, bh);
                    }
                    for (int y = 1; y < PanelRows; y++)
                    {
                        int py = (y * PanelHeight - ly0) * cell;
                        if (py < 0 || py > bh) continue;
                        g.DrawLine(_panelPen, 0, py, bw, py);
                    }
                }
            }

            // HSR: a red cross on every LED (or module / line) reported shorted / open. Drawn into the frame (like the
            // grid) so the whole picture still reaches the screen in one blit, and drawn last so it is always full red.
            private void DrawFaultsInto(Bitmap bmp, int cell, int lx0, int ly0, int bw, int bh)
            {
                using (Graphics g = Graphics.FromImage(bmp))
                {
                    g.SmoothingMode = SmoothingMode.AntiAlias;

                    foreach (Rectangle r in _faultRects)
                    {
                        int x0 = (r.Left - lx0) * cell, y0 = (r.Top - ly0) * cell;
                        int x1 = (r.Right - lx0) * cell, y1 = (r.Bottom - ly0) * cell;

                        // One LED: a small cross centred exactly on it, at least FaultMarkMinPx wide so it is visible even
                        // when an LED is only a few pixels. A module or a line keeps the full-size cross.
                        float width;
                        if (r.Width == 1 && r.Height == 1)
                        {
                            int pad = Math.Max(0, (FaultMarkMinPx - cell + 1) / 2);
                            x0 -= pad; y0 -= pad; x1 += pad; y1 += pad;
                            width = Math.Max(1, cell / 2);
                        }
                        else
                        {
                            width = Math.Max(2, cell);
                        }

                        if (x1 < 0 || y1 < 0 || x0 > bw || y0 > bh)
                            continue; // outside the part of the board that is rendered

                        // The dark fringe first, then the red cross on top, so the two diagonals do not cut each other.
                        _faultOutlinePen.Width = width + 2;
                        _faultPen.Width = width;
                        g.DrawLine(_faultOutlinePen, x0, y0, x1, y1);
                        g.DrawLine(_faultOutlinePen, x1, y0, x0, y1);
                        g.DrawLine(_faultPen, x0, y0, x1, y1);
                        g.DrawLine(_faultPen, x1, y0, x0, y1);
                    }
                }
            }

            private void RenderLocked()
            {
                var watch = Stopwatch.StartNew();

                int cell = _cell;
                int canvasW = PreviewWidth * cell;
                int canvasH = PreviewHeight * cell;

                // Visible region of the canvas (canvas px).
                int rx = Math.Max(0, Math.Min(_viewX, canvasW - 1));
                int ry = Math.Max(0, Math.Min(_viewY, canvasH - 1));
                int rw = Math.Max(1, Math.Min(_viewW, canvasW - rx));
                int rh = Math.Max(1, Math.Min(_viewH, canvasH - ry));

                // Expand to whole LEDs so every dot is rendered completely.
                int lx0 = rx / cell, ly0 = ry / cell;
                int lx1 = Math.Min(PreviewWidth, (rx + rw + cell - 1) / cell);
                int ly1 = Math.Min(PreviewHeight, (ry + rh + cell - 1) / cell);
                int lw = Math.Max(1, lx1 - lx0), lh = Math.Max(1, ly1 - ly0);
                int bw = lw * cell, bh = lh * cell;

                // 1) brightness on the small canvas (cheap), then to BGRA
                Mat input = _source;
                float brightness = _brightness;
                if (brightness < 0.999f)
                {
                    if (_scaled == null) _scaled = new Mat();
                    _source.ConvertTo(_scaled, MatType.CV_8UC3, brightness);
                    input = _scaled;
                }
                if (_small4 == null) _small4 = new Mat();
                Cv2.CvtColor(input, _small4, ColorConversionCodes.BGR2BGRA);

                // 2) back buffer (with slack so small scroll/size changes do not reallocate) and mask
                if (_back == null || _back.Width < bw || _back.Height < bh)
                {
                    Bitmap old = _back;
                    _back = new Bitmap(Math.Min(canvasW, bw + 2 * cell), Math.Min(canvasH, bh + 2 * cell), PixelFormat.Format32bppPArgb);
                    if (old != null) old.Dispose(); // never shown: safe to dispose
                }
                if (cell > 1 && (_mask == null || _maskCell != cell))
                {
                    if (_mask != null) _mask.Dispose();
                    _mask = BuildMask(cell);
                    _maskCell = cell;
                }

                // 3) enlarge each visible LED to cell x cell pixels, apply the dot mask, write straight into the bitmap
                BitmapData data = _back.LockBits(new Rectangle(0, 0, bw, bh), ImageLockMode.WriteOnly, PixelFormat.Format32bppPArgb);
                try
                {
                    using (var srcRoi = new Mat(_small4, new CvRect(lx0, ly0, lw, lh)))
                    using (Mat dst = Mat.FromPixelData(bh, bw, MatType.CV_8UC4, data.Scan0, data.Stride))
                    {
                        if (cell == 1)
                        {
                            srcRoi.CopyTo(dst);
                        }
                        else
                        {
                            Cv2.Resize(srcRoi, dst, new CvSize(bw, bh), 0, 0, InterpolationFlags.Nearest);
                            using (var maskRoi = new Mat(_mask, new CvRect(0, 0, bw, bh)))
                                Cv2.Multiply(dst, maskRoi, dst, 1.0 / 255.0);
                        }
                    }
                }
                finally
                {
                    _back.UnlockBits(data);
                }

                if (_showPanelGrid && cell >= 2)
                    DrawGridInto(_back, cell, lx0, ly0, bw, bh);

                // HSR: red cross over every module reported shorted / open.
                if (_faultRects.Length > 0)
                    DrawFaultsInto(_back, cell, lx0, ly0, bw, bh);

                // 4) publish
                var info = new FrameInfo
                {
                    Cell = cell,
                    CanvasX = rx,
                    CanvasY = ry,
                    SrcX = rx - lx0 * cell,
                    SrcY = ry - ly0 * cell,
                    Width = rw,
                    Height = rh
                };
                lock (_frameLock)
                {
                    Bitmap shown = _front;
                    _front = _back;
                    _back = shown;
                    _frontInfo = info;
                }

                double renderMs = watch.Elapsed.TotalMilliseconds;
                _renderMsAvg = _renderMsAvg * 0.9 + renderMs * 0.1;
                if (renderMs > _renderMsPeak) _renderMsPeak = renderMs;
            }

            // One LED = a softly-edged rounded square on a near-black background (the unlit LED housing).
            private static Mat BuildMask(int cell)
            {
                const int Super = 4;
                var tile = new byte[cell * cell * 4];
                double radius = cell * 0.46;
                double r4 = Math.Pow(radius, 4);
                double centre = cell / 2.0;

                for (int y = 0; y < cell; y++)
                {
                    for (int x = 0; x < cell; x++)
                    {
                        int hits = 0;
                        for (int sy = 0; sy < Super; sy++)
                        {
                            for (int sx = 0; sx < Super; sx++)
                            {
                                double px = x + (sx + 0.5) / Super - centre;
                                double py = y + (sy + 0.5) / Super - centre;
                                if (Math.Pow(Math.Abs(px), 4) + Math.Pow(Math.Abs(py), 4) <= r4) hits++;
                            }
                        }
                        double coverage = hits / (double)(Super * Super);
                        byte v = (byte)(12 + 243 * coverage);
                        int i = (y * cell + x) * 4;
                        tile[i] = v; tile[i + 1] = v; tile[i + 2] = v; tile[i + 3] = 255;
                    }
                }

                using (var tileMat = new Mat(cell, cell, MatType.CV_8UC4))
                {
                    Marshal.Copy(tile, 0, tileMat.Data, tile.Length);
                    var mask = new Mat();
                    Cv2.Repeat(tileMat, PreviewHeight, PreviewWidth, mask);
                    return mask;
                }
            }

            // Coalesced: at most one repaint request is pending, so the UI queue can never back up.
            private void RequestRepaint()
            {
                if (Interlocked.Exchange(ref _repaintQueued, 1) != 0) return;
                Interlocked.Exchange(ref _repaintRequestedAt, Stopwatch.GetTimestamp());
                try
                {
                    if (IsHandleCreated && !IsDisposed)
                    {
                        BeginInvoke((Action)(() =>
                        {
                            Interlocked.Exchange(ref _repaintQueued, 0);
                            if (!IsDisposed) { Invalidate(); Update(); } // Update(): paint now, not after the queue drains
                        }));
                    }
                    else
                    {
                        Interlocked.Exchange(ref _repaintQueued, 0);
                    }
                }
                catch (InvalidOperationException)
                {
                    Interlocked.Exchange(ref _repaintQueued, 0);
                }
            }

            // Safety net: if the visible window changed in a way no event told us about (mouse wheel, ...),
            // re-render once on the UI thread.
            private void QueueRerender()
            {
                if (Interlocked.Exchange(ref _rerenderQueued, 1) != 0) return;
                try
                {
                    if (IsHandleCreated && !IsDisposed)
                    {
                        BeginInvoke((Action)(() =>
                        {
                            Interlocked.Exchange(ref _rerenderQueued, 0);
                            if (IsDisposed) return;
                            SyncView();
                            RerenderNow();
                        }));
                    }
                    else
                    {
                        Interlocked.Exchange(ref _rerenderQueued, 0);
                    }
                }
                catch (InvalidOperationException)
                {
                    Interlocked.Exchange(ref _rerenderQueued, 0);
                }
            }

            protected override void OnScroll(ScrollEventArgs se)
            {
                base.OnScroll(se);
                SyncView();
                RerenderNow();
                Invalidate();
            }

            protected override void OnSizeChanged(EventArgs e)
            {
                base.OnSizeChanged(e);
                SyncView();
                RerenderNow();
                Invalidate();
            }

            protected override void OnPaint(PaintEventArgs e)
            {
                var watch = Stopwatch.StartNew();
                long requestedAt = Interlocked.Exchange(ref _repaintRequestedAt, 0);
                if (requestedAt != 0)
                {
                    double lag = (Stopwatch.GetTimestamp() - requestedAt) * 1000.0 / Stopwatch.Frequency;
                    if (lag > _uiLagPeak) _uiLagPeak = lag;
                }
                Graphics g = e.Graphics;
                g.Clear(BackColor);

                int vx = -AutoScrollPosition.X, vy = -AutoScrollPosition.Y;
                if (vx != _viewX || vy != _viewY || ClientSize.Width != _viewW || ClientSize.Height != _viewH)
                    QueueRerender();

                lock (_frameLock)
                {
                    if (_disposed) return;

                    if (_front == null)
                    {
                        using (var brush = new SolidBrush(Color.Gainsboro))
                        using (var font = new Font("Segoe UI", 11F, FontStyle.Regular))
                        {
                            string message = "AVDB LED PREVIEW  |  " + PreviewWidth + " × " + PreviewHeight + " RGB";
                            SizeF size = g.MeasureString(message, font);
                            g.DrawString(message, font, brush,
                                (ClientSize.Width - size.Width) / 2, (ClientSize.Height - size.Height) / 2);
                        }
                        return;
                    }

                    int cell = _cell;
                    FrameInfo info = _frontInfo;

                    // Board smaller than the window: centre it. Otherwise it is positioned by the scroll offset.
                    int cx = Math.Max(0, (ClientSize.Width - PreviewWidth * cell) / 2);
                    int cy = Math.Max(0, (ClientSize.Height - PreviewHeight * cell) / 2);

                    if (info.Cell == cell)
                    {
                        // Explicit 1:1 pixel copy of just the visible part: no scaling, no colour matrix.
                        g.CompositingMode = CompositingMode.SourceCopy;
                        g.InterpolationMode = InterpolationMode.NearestNeighbor;
                        g.DrawImage(_front,
                            new Rectangle(info.CanvasX - vx + cx, info.CanvasY - vy + cy, info.Width, info.Height),
                            info.SrcX, info.SrcY, info.Width, info.Height, GraphicsUnit.Pixel);
                        g.CompositingMode = CompositingMode.SourceOver;
                        Interlocked.Increment(ref _paintedFrames);
                    }
                }

                double paintMs = watch.Elapsed.TotalMilliseconds;
                _paintMsAvg = _paintMsAvg * 0.9 + paintMs * 0.1;
                if (paintMs > _paintMsPeak) _paintMsPeak = paintMs;
            }

            protected override void Dispose(bool disposing)
            {
                if (disposing)
                {
                    lock (_renderLock)
                        lock (_frameLock)
                        {
                            _disposed = true;
                            if (_front != null) { _front.Dispose(); _front = null; }
                            if (_back != null) { _back.Dispose(); _back = null; }
                            if (_source != null) { _source.Dispose(); _source = null; }
                            if (_scaled != null) { _scaled.Dispose(); _scaled = null; }
                            if (_small4 != null) { _small4.Dispose(); _small4 = null; }
                            if (_mask != null) { _mask.Dispose(); _mask = null; }
                            _panelPen.Dispose();
                            _boardPen.Dispose();
                            _faultPen.Dispose();
                            _faultOutlinePen.Dispose();
                        }
                }
                base.Dispose(disposing);
            }
        }
    }
}