using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace IPISv2.Controls
{
    public partial class FrmAdvertisementPreview : Form
    {
        public class PreviewItem
        {
            public string AdvType { get; set; } = string.Empty;
            public string FilePath { get; set; } = string.Empty;
            public string MessageText { get; set; } = string.Empty;
            public int PlayDuration { get; set; }
        }

        public string AdvertisementType { get; set; } = string.Empty;

        public string FilePath { get; set; } = string.Empty;

        public string MessageText { get; set; } = string.Empty;

        public DataTable? TrainInfoTable { get; set; }

        public List<PreviewItem>? PlaylistItems { get; set; }
        private int _currentItemIndex = 0;
        private System.Windows.Forms.Timer? _playlistTimer;
        private DataGridView? _trainGrid;

        public FrmAdvertisementPreview()
        {
            InitializeComponent();
            this.Load += FrmAdvertisementPreview_Load;
        }

        private void panel1_Paint(object sender, PaintEventArgs e)
        {

        }

        private void btnClose_Click(object sender, EventArgs e)
        {
            this.Close();
        }

        protected override void OnFormClosing(FormClosingEventArgs e)
        {
            if (_playlistTimer != null)
            {
                _playlistTimer.Stop();
                _playlistTimer.Dispose();
                _playlistTimer = null;
            }
            try
            {
                if (axWindowsMediaPlayer1 != null)
                {
                    axWindowsMediaPlayer1.Ctlcontrols.stop();
                }
            }
            catch { }
            base.OnFormClosing(e);
        }

        private void FrmAdvertisementPreview_Load(object sender, EventArgs e)
        {
            if (PlaylistItems != null && PlaylistItems.Count > 0)
            {
                _currentItemIndex = 0;
                PlayPlaylistItem(_currentItemIndex);
            }
            else
            {
                switch (AdvertisementType)
                {
                    case "Image":
                        ShowImagePreview(FilePath);
                        break;

                    case "Video":
                        ShowVideoPreview(FilePath);
                        break;

                    case "Message":
                    case "GENERAL MESSAGE":
                        ShowMessagePreview(MessageText);
                        break;

                    case "Train Info":
                        ShowTrainInfoPreview(TrainInfoTable);
                        break;
                }
            }
        }

        private void PlayPlaylistItem(int index)
        {
            if (PlaylistItems == null || PlaylistItems.Count == 0) return;

            if (index < 0 || index >= PlaylistItems.Count)
            {
                _currentItemIndex = 0;
                index = 0;
            }

            var item = PlaylistItems[index];

            switch (item.AdvType)
            {
                case "Image":
                    ShowImagePreview(item.FilePath);
                    break;

                case "Video":
                    ShowVideoPreview(item.FilePath);
                    break;

                case "Message":
                case "GENERAL MESSAGE":
                    ShowMessagePreview(item.MessageText);
                    break;
                case "Train Info":
                    ShowTrainInfoPreview(TrainInfoTable);
                    break;
                default:
                    HideAllPreviewControls();
                    break;
            }

            int duration = item.PlayDuration;
            if (duration <= 0)
            {
                duration = 5;
            }

            if (_playlistTimer == null)
            {
                _playlistTimer = new System.Windows.Forms.Timer();
                _playlistTimer.Tick += PlaylistTimer_Tick;
            }
            else
            {
                _playlistTimer.Stop();
            }

            _playlistTimer.Interval = duration * 1000;
            _playlistTimer.Start();
        }

        private void PlaylistTimer_Tick(object? sender, EventArgs e)
        {
            _currentItemIndex++;
            PlayPlaylistItem(_currentItemIndex);
        }

        private void HideAllPreviewControls()
        {
            pictureBoxPreview.Visible = false;

            rtbPreview.Visible = false;

            if (_trainGrid != null) _trainGrid.Visible = false;

            try
            {
                axWindowsMediaPlayer1.Ctlcontrols.stop();
            }
            catch { }
            axWindowsMediaPlayer1.Visible = false;
        }
        //Image Preview
        private void ShowImagePreview(string imagePath)
        {

            HideAllPreviewControls();

            if (!File.Exists(imagePath))
            {
                MessageBox.Show("Image not found.");
                return;
            }

            string ext = Path.GetExtension(imagePath).ToLowerInvariant();

            if (!new[]
            {
                ".bmp",
                ".jpeg",
                ".jpg",
                ".png",
                ".tiff",
                ".tif"
            }.Contains(ext))
            {
                MessageBox.Show("Unsupported image format.");
                return;
            }

            pictureBoxPreview.Image = Image.FromFile(imagePath);

            pictureBoxPreview.Visible = true;
        }
        //Video Preview
        private void ShowVideoPreview(string videoPath)
        {
            HideAllPreviewControls();

            if (!File.Exists(videoPath))
            {
                MessageBox.Show("Video file not found.");
                return;
            }

            string ext = Path.GetExtension(videoPath).ToLowerInvariant();

            if (!new[]
            {
                ".mpeg",
                ".mp4",
                ".wmv",
                ".avi",
                ".mov",
                ".dat",
                ".wam"
            }.Contains(ext))
            {
                MessageBox.Show("Unsupported video format.");
                return;
            }

            axWindowsMediaPlayer1.Visible = true;

            axWindowsMediaPlayer1.URL = videoPath;

            axWindowsMediaPlayer1.Ctlcontrols.stop();

            axWindowsMediaPlayer1.Ctlcontrols.play();
        }
        private void ShowMessagePreview(string message)
        {
            HideAllPreviewControls();

            rtbPreview.Clear();
            rtbPreview.Text = message;

            rtbPreview.SelectionStart = 0;
            rtbPreview.SelectionLength = 0;

            rtbPreview.Visible = true;
        }


        //Train Info Preview (first result set of USP_GET_LIVE_DATA_TV_PLAYLIST)
        private void ShowTrainInfoPreview(DataTable? table)
        {
            HideAllPreviewControls();
            EnsureTrainGrid();
            var grid = _trainGrid!;
            grid.Rows.Clear();

            if (table == null || table.Rows.Count == 0)
            {
                int r = grid.Rows.Add("-", "No train information (check TVD board is active)", "", "--:--", "--:--", "-", "");
                grid.Rows[r].DefaultCellStyle.ForeColor = Color.DarkRed;
            }
            else
            {
                foreach (DataRow row in table.Rows)
                {
                    int r = grid.Rows.Add(
                        Merge(Col(row, "TNO")),
                        Merge(Col(row, "TNE")),
                        Col(row, "ADF"),
                        Col(row, "SAT"),
                        Col(row, "SDT"),
                        Col(row, "PNO"),
                        FormatStatus(Col(row, "STA")));

                    // StatusColour can be blank (as for TERMINATED in the sample data); fall back to dark red
                    // for any non-empty status, same as TrainInfoTablePreviewControl does.
                    if (TryParseColour(Col(row, "StatusColour"), out Color statusColour))
                        grid.Rows[r].Cells["STA"].Style.ForeColor = statusColour;
                    else if (!string.IsNullOrWhiteSpace(Convert.ToString(grid.Rows[r].Cells["STA"].Value)))
                        grid.Rows[r].Cells["STA"].Style.ForeColor = Color.DarkRed;
                }
            }

            grid.Visible = true;
            grid.BringToFront();
        }

        private void EnsureTrainGrid()
        {
            if (_trainGrid != null) return;

            _trainGrid = new DataGridView
            {
                Dock = DockStyle.Fill,
                ReadOnly = true,
                AllowUserToAddRows = false,
                AllowUserToDeleteRows = false,
                AllowUserToResizeRows = false,
                RowHeadersVisible = false,
                MultiSelect = false,
                SelectionMode = DataGridViewSelectionMode.FullRowSelect,
                BackgroundColor = Color.White,
                BorderStyle = BorderStyle.None,
                EnableHeadersVisualStyles = false,
                AutoSizeRowsMode = DataGridViewAutoSizeRowsMode.AllCells,
                Visible = false
            };
            _trainGrid.ColumnHeadersDefaultCellStyle.BackColor = Color.FromArgb(35, 55, 80);
            _trainGrid.ColumnHeadersDefaultCellStyle.ForeColor = Color.White;
            _trainGrid.ColumnHeadersDefaultCellStyle.Font = new Font("Segoe UI", 9F, FontStyle.Bold);
            _trainGrid.DefaultCellStyle.Font = new Font("Segoe UI", 10F);
            _trainGrid.DefaultCellStyle.WrapMode = DataGridViewTriState.True;

            AddTrainColumn("TNO", "Train No.", 110, false);
            AddTrainColumn("TNE", "Train Name", 220, true);
            AddTrainColumn("ADF", "A/D", 50, false);
            AddTrainColumn("SAT", "Arrival", 80, false);
            AddTrainColumn("SDT", "Departure", 85, false);
            AddTrainColumn("PNO", "PF", 50, false);
            AddTrainColumn("STA", "Status", 200, true);

            // Same host as the image/video/message previews
            Control host = pictureBoxPreview.Parent ?? this;
            host.Controls.Add(_trainGrid);
        }

        private void AddTrainColumn(string name, string header, int width, bool fill)
        {
            _trainGrid!.Columns.Add(new DataGridViewTextBoxColumn
            {
                Name = name,
                HeaderText = header,
                Width = width,
                AutoSizeMode = fill ? DataGridViewAutoSizeColumnMode.Fill : DataGridViewAutoSizeColumnMode.None,
                SortMode = DataGridViewColumnSortMode.NotSortable
            });
        }

        private static string Col(DataRow row, string column)
        {
            if (!row.Table.Columns.Contains(column) || row[column] == DBNull.Value) return string.Empty;
            return Convert.ToString(row[column])?.Trim() ?? string.Empty;
        }

        // StatusColour may be "#RRGGBB", a colour name, or "R,G,B"
        private static bool TryParseColour(string value, out Color colour)
        {
            colour = Color.Empty;
            if (string.IsNullOrWhiteSpace(value)) return false;
            try
            {
                string[] parts = value.Split(',');
                if (parts.Length == 3
                    && int.TryParse(parts[0].Trim(), out int red)
                    && int.TryParse(parts[1].Trim(), out int green)
                    && int.TryParse(parts[2].Trim(), out int blue))
                {
                    colour = Color.FromArgb(Math.Clamp(red, 0, 255), Math.Clamp(green, 0, 255), Math.Clamp(blue, 0, 255));
                    return true;
                }
                colour = ColorTranslator.FromHtml(value.Trim());
                return !colour.IsEmpty;
            }
            catch
            {
                return false;
            }
        }

        // MERGE trains come back as "12345#67890" / "Name A#Name B"
        private static string Merge(string value) => value.Replace("#", " / ");

        // STA is either a plain status code, or "EN#HI#REG|-STATION_EN#STATION_HI#STATION_REG"
        private static string FormatStatus(string sta)
        {
            if (string.IsNullOrWhiteSpace(sta)) return string.Empty;
            int bar = sta.IndexOf('|');
            if (bar < 0) return sta.Trim();

            string status = sta.Substring(0, bar).Split('#')[0].Trim();
            string station = sta.Substring(bar + 1).TrimStart('-').Split('#')[0].Trim();
            return station.Length > 0 ? status + " - " + station : status;
        }
    }
}