using IPISv2.HealthStatusReport;
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Windows.Forms;

namespace IPISv2
{
    public partial class ucHSR : UserControl
    {
        private LivePreview livePreviewControl;
        private VdbLivePreviewControl vdbLivePreviewControl;
        private AvdbLivePreviewControl avdbLivePreviewControl;
        private TableLayoutPanel vdbPreviewLayout;
        private Panel vdbPreviewScrollPanel;
        private bool isSyncing = false;

        private Color selectedTabBackColor = Color.FromArgb(173, 216, 230);
        private Color selectedTabForeColor = Color.FromArgb(0, 51, 102);
        private Color unselectedTabBackColor = Color.FromArgb(55, 60, 75);
        private Color unselectedTabForeColor = Color.FromArgb(200, 200, 210);
        private Color tabBorderColor = Color.FromArgb(100, 110, 130);

        public ucHSR()
        {
            InitializeComponent();
            if (IsInDesignMode()) return;

            InitializeLivePreview();
            InitializeVdbLivePreview();
            tabControl1.DrawMode = TabDrawMode.OwnerDrawFixed;
        }

        private void InitializeLivePreview()
        {
            livePreviewControl = new LivePreview();
            livePreviewControl.Dock = DockStyle.Fill;
            tabPageLivePreview.Controls.Add(livePreviewControl);
            livePreviewControl.BoardTypeChanged += (s, ev) =>
            {
                if (isSyncing) return;
                isSyncing = true;
                isSyncing = false;
            };
        }

        private void InitializeVdbLivePreview()
        {
            // A vertically scrollable page with one full-height section per preview.
            vdbPreviewScrollPanel = new Panel
            {
                Dock = DockStyle.Fill,
                AutoScroll = true,
                BackColor = tabPageVdbLivePreview.BackColor
            };

            const int previewSectionHeight = 620;

            vdbPreviewLayout = new TableLayoutPanel
            {
                Dock = DockStyle.Top,
                ColumnCount = 1,
                RowCount = 2,
                Height = previewSectionHeight * 2,
                Margin = Padding.Empty,
                Padding = Padding.Empty,
                BackColor = tabPageVdbLivePreview.BackColor,
                GrowStyle = TableLayoutPanelGrowStyle.FixedSize
            };
            vdbPreviewLayout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100F));
            vdbPreviewLayout.RowStyles.Add(new RowStyle(SizeType.Absolute, previewSectionHeight));
            vdbPreviewLayout.RowStyles.Add(new RowStyle(SizeType.Absolute, previewSectionHeight));

            vdbLivePreviewControl = new VdbLivePreviewControl
            {
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 0, 0, 6)
            };

            avdbLivePreviewControl = new AvdbLivePreviewControl
            {
                Dock = DockStyle.Fill,
                Margin = new Padding(0, 6, 0, 0)
            };

            vdbPreviewLayout.Controls.Add(vdbLivePreviewControl, 0, 0);
            vdbPreviewLayout.Controls.Add(avdbLivePreviewControl, 0, 1);

            vdbPreviewScrollPanel.Controls.Add(vdbPreviewLayout);
            tabPageVdbLivePreview.Controls.Add(vdbPreviewScrollPanel);
            tabControl1.SelectedIndexChanged += TabControl1_SelectedIndexChanged;
        }

        private void cmbHSRBoardSelect_SelectedIndexChanged(object sender, EventArgs e)
        {
            // Kept as an event-handler entry point for existing form wiring.
            // VDB selection is managed inside VdbLivePreviewControl.
            if (isSyncing) return;
        }

        private void TabControl1_SelectedIndexChanged(object sender, EventArgs e)
        {
            if (tabControl1.SelectedTab == tabPageLivePreview && livePreviewControl != null)
                livePreviewControl.BringToFront();
            else if (tabControl1.SelectedTab == tabPageVdbLivePreview && vdbPreviewScrollPanel != null)
                vdbPreviewScrollPanel.BringToFront();

            tabControl1.Invalidate();
        }

        private void tabControl1_DrawItem(object sender, DrawItemEventArgs e)
        {
            TabControl tabControl = sender as TabControl;
            if (tabControl == null) return;

            Graphics g = e.Graphics;
            Rectangle tabRect = tabControl.GetTabRect(e.Index);
            bool isSelected = e.Index == tabControl.SelectedIndex;
            Color backColor = isSelected ? selectedTabBackColor : unselectedTabBackColor;
            Color foreColor = isSelected ? selectedTabForeColor : unselectedTabForeColor;

            using (LinearGradientBrush brush = new LinearGradientBrush(tabRect, backColor,
                isSelected ? Color.FromArgb(200, 230, 245) : Color.FromArgb(45, 50, 65), LinearGradientMode.Vertical))
                g.FillRectangle(brush, tabRect);

            using (Pen borderPen = new Pen(tabBorderColor, 1))
            {
                if (isSelected)
                {
                    g.DrawLine(borderPen, tabRect.Left, tabRect.Bottom - 1, tabRect.Right, tabRect.Bottom - 1);
                    g.DrawLine(borderPen, tabRect.Left, tabRect.Top, tabRect.Left, tabRect.Bottom - 1);
                    g.DrawLine(borderPen, tabRect.Right - 1, tabRect.Top, tabRect.Right - 1, tabRect.Bottom - 1);
                    using (Pen glowPen = new Pen(Color.FromArgb(100, 173, 216, 230), 3))
                        g.DrawLine(glowPen, tabRect.Left + 4, tabRect.Bottom - 1, tabRect.Right - 4, tabRect.Bottom - 1);
                }
                else
                    g.DrawRectangle(borderPen, tabRect);
            }

            using (StringFormat stringFormat = new StringFormat())
            using (SolidBrush textBrush = new SolidBrush(foreColor))
            {
                stringFormat.Alignment = StringAlignment.Center;
                stringFormat.LineAlignment = StringAlignment.Center;
                Rectangle textRect = new Rectangle(tabRect.X + 2, tabRect.Y + 2, tabRect.Width - 4, tabRect.Height - 4);
                g.DrawString(tabControl.TabPages[e.Index].Text, tabControl.Font, textBrush, textRect, stringFormat);
            }

            if (isSelected)
            {
                using (SolidBrush indicatorBrush = new SolidBrush(Color.FromArgb(70, 130, 180)))
                    g.FillEllipse(indicatorBrush, new Rectangle(tabRect.X + 5, tabRect.Y + 5, 6, 6));
            }
        }

        private bool IsInDesignMode()
        {
            if (System.ComponentModel.LicenseManager.UsageMode == System.ComponentModel.LicenseUsageMode.Designtime)
                return true;

            Control ctrl = this;
            while (ctrl != null)
            {
                if (ctrl.Site != null && ctrl.Site.DesignMode)
                    return true;
                ctrl = ctrl.Parent;
            }
            return false;
        }

        protected override void OnResize(EventArgs e)
        {
            base.OnResize(e);
            if (tabControl1 != null) tabControl1.Invalidate();
        }
    }
}
