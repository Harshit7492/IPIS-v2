using IPISv2.HealthStatus.OVDTrainInfo;
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Threading;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace IPISv2.Controls
{
    /// <summary>
    /// Plain tabular TRAININFO preview. Reuses the existing database repository and
    /// language/status formatting, but does not use the LED renderer or OpenCV.
    /// </summary>
    public sealed class TrainInfoTablePreviewControl : UserControl
    {
        private readonly DataGridView _grid = new DataGridView();
        private readonly ComboBox _language = new ComboBox();
        private readonly Label _status = new Label();
        private readonly Button _refresh = new Button();
        private readonly System.Windows.Forms.Timer _timer = new System.Windows.Forms.Timer();
        private readonly object _refreshLock = new object();
        private bool _refreshing;
        private bool _started;
        private TrainInfoSnapshot _snapshot;

        private sealed class LanguageOption
        {
            public string Code;
            public string Caption;
            public override string ToString() { return Caption; }
        }

        public TrainInfoTablePreviewControl()
        {
            BuildInterface();
            _timer.Interval = 5000;
            _timer.Tick += async (s, e) => await RefreshPreviewAsync();
            Load += async (s, e) =>
            {
                if (_started) return;
                _started = true;
                await RefreshPreviewAsync();
                _timer.Start();
            };
        }

        private void BuildInterface()
        {
            Dock = DockStyle.Fill;
            BackColor = Color.FromArgb(242, 245, 249);
            Padding = new Padding(12);

            var root = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = 3, BackColor = BackColor };
            root.RowStyles.Add(new RowStyle(SizeType.Absolute, 46));
            root.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
            root.RowStyles.Add(new RowStyle(SizeType.Absolute, 28));
            Controls.Add(root);

            var toolbar = new FlowLayoutPanel { Dock = DockStyle.Fill, WrapContents = false, Padding = new Padding(0, 5, 0, 0) };
            toolbar.Controls.Add(new Label { Text = "Language:", AutoSize = true, Margin = new Padding(3, 8, 6, 0) });
            _language.DropDownStyle = ComboBoxStyle.DropDownList;
            _language.Width = 150;
            _language.SelectedIndexChanged += (s, e) => RenderSnapshot();
            toolbar.Controls.Add(_language);

            _refresh.Text = "Refresh";
            _refresh.Width = 90;
            _refresh.Height = 30;
            _refresh.FlatStyle = FlatStyle.Flat;
            _refresh.BackColor = Color.FromArgb(45, 85, 125);
            _refresh.ForeColor = Color.White;
            _refresh.FlatAppearance.BorderSize = 0;
            _refresh.Click += async (s, e) => await RefreshPreviewAsync();
            toolbar.Controls.Add(_refresh);
            root.Controls.Add(toolbar, 0, 0);

            _grid.Dock = DockStyle.Fill;
            _grid.ReadOnly = true;
            _grid.AllowUserToAddRows = false;
            _grid.AllowUserToDeleteRows = false;
            _grid.AllowUserToResizeRows = false;
            _grid.MultiSelect = false;
            _grid.SelectionMode = DataGridViewSelectionMode.FullRowSelect;
            _grid.RowHeadersVisible = false;
            _grid.AutoGenerateColumns = false;
            _grid.BackgroundColor = Color.White;
            _grid.BorderStyle = BorderStyle.FixedSingle;
            _grid.GridColor = Color.FromArgb(215, 222, 230);
            _grid.EnableHeadersVisualStyles = false;
            _grid.ColumnHeadersDefaultCellStyle.BackColor = Color.FromArgb(35, 55, 80);
            _grid.ColumnHeadersDefaultCellStyle.ForeColor = Color.White;
            _grid.ColumnHeadersDefaultCellStyle.Font = new Font("Segoe UI", 9F, FontStyle.Bold);
            _grid.DefaultCellStyle.Font = new Font("Segoe UI", 10F);
            _grid.DefaultCellStyle.WrapMode = DataGridViewTriState.True;
            _grid.AutoSizeRowsMode = DataGridViewAutoSizeRowsMode.AllCells;

            AddColumn("TrainNo", "Train No.", 95, DataGridViewAutoSizeColumnMode.None);
            AddColumn("TrainName", "Train Name", 220, DataGridViewAutoSizeColumnMode.Fill);
            AddColumn("Arrival", "Arrival", 90, DataGridViewAutoSizeColumnMode.None);
            AddColumn("Departure", "Departure", 90, DataGridViewAutoSizeColumnMode.None);
            AddColumn("Platform", "Platform", 85, DataGridViewAutoSizeColumnMode.None);
            AddColumn("Status", "Status", 260, DataGridViewAutoSizeColumnMode.Fill);
            root.Controls.Add(_grid, 0, 1);

            _status.Dock = DockStyle.Fill;
            _status.TextAlign = ContentAlignment.MiddleLeft;
            _status.ForeColor = Color.FromArgb(75, 85, 100);
            _status.Font = new Font("Segoe UI", 8.5F);
            _status.Text = "Waiting for train information...";
            root.Controls.Add(_status, 0, 2);
        }

        private void AddColumn(string name, string header, int width, DataGridViewAutoSizeColumnMode mode)
        {
            _grid.Columns.Add(new DataGridViewTextBoxColumn { Name = name, HeaderText = header, Width = width, AutoSizeMode = mode, SortMode = DataGridViewColumnSortMode.NotSortable });
        }

        private async Task RefreshPreviewAsync()
        {
            lock (_refreshLock)
            {
                if (_refreshing || IsDisposed || Disposing) return;
                _refreshing = true;
            }
            _refresh.Enabled = false;
            try
            {
                // Executes dbo.USP_GET_LIVE_DATA_OVD and reads OVDLINECOLORS on a worker thread.
                TrainInfoSnapshot loaded = await Task.Run(() => TrainInfoRepository.Load(CancellationToken.None));
                if (IsDisposed || Disposing) return;
                _snapshot = loaded;
                PopulateLanguages();
                RenderSnapshot();
                _status.Text = "Loaded " + loaded.Rows.Count + " train(s) | Procedure: dbo.USP_GET_LIVE_DATA_OVD"
                    + " | PTO: " + (loaded.Settings.Pto > 0 ? loaded.Settings.Pto.ToString("0.#") + " sec" : "default")
                    + " | Auto refresh: 5 sec"
                    + (loaded.Warnings.Count > 0 ? " | Warnings: " + loaded.Warnings.Count : "");
            }
            catch (Exception ex)
            {
                if (!IsDisposed) _status.Text = "Could not load train information: " + ex.Message;
            }
            finally
            {
                lock (_refreshLock) _refreshing = false;
                if (!IsDisposed) _refresh.Enabled = true;
            }
        }

        private void PopulateLanguages()
        {
            if (_snapshot == null) return;
            string previous = (_language.SelectedItem as LanguageOption)?.Code;
            List<string> languages = TrainInfoText.ParseLanguages(_snapshot.Settings.Lang);
            _language.Items.Clear();
            foreach (string code in languages)
            {
                string caption = code == TrainInfoText.Hindi ? "Hindi" : code == TrainInfoText.Regional ? "Regional" : "English";
                _language.Items.Add(new LanguageOption { Code = code, Caption = caption });
            }
            int selected = 0;
            for (int i = 0; i < _language.Items.Count; i++)
                if (!string.IsNullOrEmpty(previous) && ((LanguageOption)_language.Items[i]).Code == previous) selected = i;
            if (_language.Items.Count > 0) _language.SelectedIndex = selected;
        }

        private void RenderSnapshot()
        {
            if (_snapshot == null || IsDisposed) return;
            string language = TrainInfoText.English;
            var selected = _language.SelectedItem as LanguageOption;
            if (selected != null) language = selected.Code;
            _grid.Rows.Clear();

            if (_snapshot.Rows.Count == 0)
            {
                int empty = _grid.Rows.Add("-", "No train information", "--:--", "--:--", "-", "");
                _grid.Rows[empty].DefaultCellStyle.ForeColor = Color.DarkRed;
                return;
            }

            // The same language and special-status rules as the LED preview are used here.
            TrainInfoPage page = TrainInfoText.BuildPage(_snapshot.Rows, language, _snapshot.Rows.Count);
            for (int i = 0; i < _snapshot.Rows.Count; i++)
            {
                TrainRowView first = page.Frame0[i];
                TrainRowView second = page.Frame1 == null ? null : page.Frame1[i];
                string status = first == null ? "" : first.Status;
                if (second != null && !string.IsNullOrWhiteSpace(second.Status) && !string.Equals(status, second.Status, StringComparison.Ordinal))
                    status = string.IsNullOrWhiteSpace(status) ? second.Status : status + " - " + second.Status;

                string arrival = first == null ? "" : first.Arrival;
                string departure = first == null ? "" : first.Departure;
                string platform = first == null ? "" : first.Platform;
                // Combine the two LED frames into one readable table row (e.g. RESCHEDULED plus its times).
                if (second != null)
                {
                    if (!string.IsNullOrWhiteSpace(second.Arrival)) arrival = second.Arrival;
                    if (!string.IsNullOrWhiteSpace(second.Departure)) departure = second.Departure;
                    if (!string.IsNullOrWhiteSpace(second.Platform)) platform = second.Platform;
                }

                int row = _grid.Rows.Add(first == null ? _snapshot.Rows[i].Tno : first.No,
                    first == null ? "" : first.Name, arrival, departure, platform, status);
                Color statusColor;
                if (TrainInfoColors.TryParse(_snapshot.Rows[i].StatusColour, out statusColor))
                    _grid.Rows[row].Cells["Status"].Style.ForeColor = statusColor;
                else if (!string.IsNullOrWhiteSpace(status))
                    _grid.Rows[row].Cells["Status"].Style.ForeColor = Color.DarkRed;
            }
        }

        protected override void Dispose(bool disposing)
        {
            if (disposing)
            {
                _timer.Stop();
                _timer.Dispose();
            }
            base.Dispose(disposing);
        }
    }
}
