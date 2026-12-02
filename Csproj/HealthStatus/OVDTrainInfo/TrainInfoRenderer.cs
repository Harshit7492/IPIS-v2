using IPISv2.HealthStatus.OVDTrainInfo;
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;

namespace IPISv2
{
    /// <summary>
    /// Draws the TRAININFO table for ONE board size (VDB 576 x 160, AVDB 384 x 160) and returns it as a BGR OpenCV Mat
    /// that goes through the board's existing preview: _preview.Present(mat).
    ///
    /// Layout (five columns, one train per row, no headings, no ADF, one platform column):
    ///     | train no | train name | arrival | departure | platform |
    /// A status row (cancelled, terminated, indefinite late ...) shows the message in ONE cell that merges
    /// arrival + departure + platform.
    ///
    /// Borders are calculated once in the constructor and reused for every frame, so every vertical border has the same
    /// X on every row and every horizontal border runs across the whole table. Text is clipped to its own cell and
    /// condensed horizontally when it is too wide, never overlapping a neighbour.
    ///
    /// Everything is drawn in memory (one reusable Bitmap); no image file is ever written. Not thread-safe: use it from
    /// the playback thread only.
    /// </summary>
    internal sealed class TrainInfoRenderer : IDisposable
    {
        public const int DefaultRowHeight = 16;   // LED rows per table row (= the panel height of the VDB)

        // Column proportions: train no | train name | arrival | departure | platform.
        private static readonly int[] ColumnWeights = { 14, 38, 18, 18, 12 };
        private const int ColumnCount = 5;

        private const int PadX = 2;               // text padding inside a cell
        private const float MinCondense = 0.55f;  // narrowest horizontal squeeze before the text is simply clipped

        private readonly int _width;
        private readonly int _height;
        private readonly int _rowHeight;
        private readonly int _rows;
        private readonly int[] _xs = new int[ColumnCount + 1];   // vertical border X positions, fixed for the renderer's life
        private readonly int[] _ys;                              // horizontal border Y positions, fixed for the renderer's life

        private readonly Bitmap _bitmap;
        private readonly Font _latinFont;
        private readonly Font _indicFont;
        private readonly StringFormat _format;
        private readonly float _latinInkTop;
        private readonly float _latinInkHeight;
        private bool _disposed;

        public TrainInfoRenderer(int width, int height, int rowHeight)
        {
            if (width < 64 || height < 12)
                throw new ArgumentOutOfRangeException("width", "TrainInfoRenderer needs at least 64 x 12 LEDs.");

            _width = width;
            _height = height;
            _rowHeight = Math.Max(10, rowHeight);
            _rows = Math.Max(1, height / _rowHeight);

            // Column borders: calculated ONCE. The first border is x = 0, the last is the right-most pixel column.
            int totalWeight = 0;
            foreach (int w in ColumnWeights) totalWeight += w;
            int cumulative = 0;
            _xs[0] = 0;
            for (int i = 0; i < ColumnCount - 1; i++)
            {
                cumulative += ColumnWeights[i];
                _xs[i + 1] = (int)Math.Round((width - 1) * (double)cumulative / totalWeight);
            }
            _xs[ColumnCount] = width - 1;

            // Row borders: calculated ONCE. Rows are _rowHeight apart; the last border is the bottom pixel row.
            _ys = new int[_rows + 1];
            for (int r = 0; r < _rows; r++) _ys[r] = r * _rowHeight;
            _ys[_rows] = height - 1;

            int fontPx = Math.Max(6, _rowHeight - 5);
            _latinFont = CreateFont(new[] { "Consolas", "Lucida Console", "Courier New" }, fontPx, true);
            // Consolas has no Indic glyphs: Hindi / Regional text always uses an Indic-capable font.
            _indicFont = CreateFont(new[] { "Nirmala UI", "Mangal", "Arial Unicode MS", "Segoe UI" }, fontPx, false);

            _format = (StringFormat)StringFormat.GenericTypographic.Clone();
            _format.Alignment = StringAlignment.Near;
            _format.LineAlignment = StringAlignment.Near;
            _format.FormatFlags |= StringFormatFlags.NoWrap;

            // Where the ink of digits / capitals sits inside the font's line box (used to centre text vertically).
            // Font.FontFamily is the font's OWN FontFamily, not a copy: it must never be disposed here (disposing it
            // breaks font.Name and every later use of font.FontFamily with "Parameter is not valid").
            using (var path = new GraphicsPath())
            {
                path.AddString("0H", _latinFont.FontFamily, (int)_latinFont.Style, _latinFont.Size, new PointF(0f, 0f), _format);
                RectangleF bounds = path.GetBounds();
                _latinInkTop = bounds.Top;
                _latinInkHeight = bounds.Height > 0f ? bounds.Height : _latinFont.Size * 0.7f;
            }

            _bitmap = new Bitmap(width, height, PixelFormat.Format24bppRgb);
        }

        /// <summary>How many trains fit on one screen.</summary>
        public int RowsPerPage { get { return _rows; } }

        /// <summary>Prepares one screen of one language (names, status texts, times) for up to RowsPerPage trains.</summary>
        public TrainInfoPage PreparePage(IList<TrainInfoRow> trains, string language)
        {
            return TrainInfoText.BuildPage(trains, language, _rows);
        }

        /// <summary>
        /// Draws one complete table and returns it as a new CV_8UC3 (BGR) Mat of exactly width x height.
        /// The caller owns (and disposes) the Mat; the preview copies it, so it can be disposed right after Present().
        /// </summary>
        public OpenCvSharp.Mat Render(TrainRowView[] rows, TrainInfoPalette palette)
        {
            if (_disposed)
                throw new ObjectDisposedException("TrainInfoRenderer");
            if (palette == null)
                palette = TrainInfoPalette.CreateDefault("defaults");

            using (Graphics g = Graphics.FromImage(_bitmap))
            {
                g.SmoothingMode = SmoothingMode.None;
                g.PixelOffsetMode = PixelOffsetMode.None;
                g.InterpolationMode = InterpolationMode.NearestNeighbor;

                g.Clear(palette.Background);
                DrawGrid(g, rows, palette);
                DrawText(g, rows, palette);
            }

            return ToMat();
        }

        // -------------------------------------------------------------------------------------------------
        // Grid
        // -------------------------------------------------------------------------------------------------

        private void DrawGrid(Graphics g, TrainRowView[] rows, TrainInfoPalette palette)
        {
            using (var horizontal = new SolidBrush(palette.HorizontalLine))
            using (var vertical = new SolidBrush(palette.VerticalLine))
            {
                // Horizontal borders: one line across the whole table, so they align on every row.
                for (int r = 0; r <= _rows; r++)
                    g.FillRectangle(horizontal, 0, _ys[r], _width, 1);

                // Vertical borders: the same X on every row. Only a merged status cell interrupts the inner borders.
                // (Drawn after the horizontals, so the joints are always the vertical colour.)
                for (int border = 0; border <= ColumnCount; border++)
                {
                    int x = _xs[border];
                    for (int r = 0; r < _rows; r++)
                    {
                        if (IsBorderMerged(RowAt(rows, r), border))
                            continue;

                        int top = _ys[r];
                        g.FillRectangle(vertical, x, top, 1, _ys[r + 1] - top + 1);
                    }
                }
            }
        }

        // Borders: 0 = left edge, 1 = no|name, 2 = name|arrival, 3 = arrival|departure, 4 = departure|platform, 5 = right edge.
        private static bool IsBorderMerged(TrainRowView row, int border)
        {
            if (row == null || !row.IsStatusRow)
                return false;
            if (row.FullWidth)
                return border >= 1 && border <= 4;
            return border == 3 || border == 4;      // status spans arrival + departure + platform
        }

        // -------------------------------------------------------------------------------------------------
        // Text
        // -------------------------------------------------------------------------------------------------

        private void DrawText(Graphics g, TrainRowView[] rows, TrainInfoPalette palette)
        {
            for (int r = 0; r < _rows; r++)
            {
                TrainRowView view = RowAt(rows, r);
                if (view == null)
                    continue;

                int top = _ys[r] + 1;
                int height = _ys[r + 1] - _ys[r] - 1;
                if (height <= 0)
                    continue;

                if (view.IsStatusRow)
                {
                    // A train's own StatusColour wins; the global message colour is the fallback.
                    Color statusColor = view.StatusColor ?? palette.MessageLine;

                    if (view.FullWidth)
                    {
                        DrawCellText(g, view.Status, statusColor, CellRect(0, ColumnCount - 1, top, height), true);
                    }
                    else
                    {
                        DrawCellText(g, view.No, palette.TrainNo, CellRect(0, 0, top, height), true);
                        DrawCellText(g, view.Name, palette.TrainName, CellRect(1, 1, top, height), false);
                        DrawCellText(g, view.Status, statusColor, CellRect(2, 4, top, height), true);
                    }
                    continue;
                }

                DrawCellText(g, view.No, palette.TrainNo, CellRect(0, 0, top, height), true);
                DrawCellText(g, view.Name, palette.TrainName, CellRect(1, 1, top, height), false);
                DrawCellText(g, view.Arrival, palette.TrainTime, CellRect(2, 2, top, height), true);
                DrawCellText(g, view.Departure, palette.TrainTime, CellRect(3, 3, top, height), true);
                DrawCellText(g, view.Platform, palette.TrainPf, CellRect(4, 4, top, height), true);
            }
        }

        // Interior of columns first..last (borders excluded).
        private Rectangle CellRect(int firstColumn, int lastColumn, int top, int height)
        {
            int left = _xs[firstColumn] + 1;
            int right = _xs[lastColumn + 1] - 1;
            return new Rectangle(left, top, Math.Max(0, right - left + 1), height);
        }

        private void DrawCellText(Graphics g, string text, Color color, Rectangle cell, bool center)
        {
            if (string.IsNullOrEmpty(text) || cell.Width <= 2 * PadX || cell.Height <= 0)
                return;

            // Hindi / Regional text (anything beyond ASCII) uses the Indic font, digits and Latin text the Latin font.
            bool indic = !TrainInfoText.IsAscii(text);
            Font font = indic ? _indicFont : _latinFont;

            // Fit: squeeze horizontally when too wide (the row height stays constant), then clip to the cell.
            float textWidth = g.MeasureString(text, font, PointF.Empty, _format).Width;
            float available = cell.Width - 2 * PadX;
            float scaleX = 1f;
            if (textWidth > available && textWidth > 0f)
                scaleX = Math.Max(MinCondense, available / textWidth);
            float drawWidth = textWidth * scaleX;

            float x = center ? cell.Left + (cell.Width - drawWidth) / 2f : cell.Left + PadX;
            x = (float)Math.Round(Math.Max(x, cell.Left + 1));

            // Vertical centring on the ink of the text (not on the font's line box).
            float inkTop, inkHeight;
            if (indic)
                MeasureInk(text, font, out inkTop, out inkHeight);
            else
            {
                inkTop = _latinInkTop;
                inkHeight = _latinInkHeight;
            }
            float y = (float)Math.Round(cell.Top + (cell.Height - inkHeight) / 2f - inkTop);

            g.TextRenderingHint = indic ? TextRenderingHint.AntiAliasGridFit : TextRenderingHint.SingleBitPerPixelGridFit;

            GraphicsState state = g.Save();
            try
            {
                g.SetClip(cell);                       // never paints outside its own cell
                g.TranslateTransform(x, y);
                if (scaleX < 0.999f)
                    g.ScaleTransform(scaleX, 1f);

                using (var brush = new SolidBrush(color))
                    g.DrawString(text, font, brush, 0f, 0f, _format);
            }
            finally
            {
                g.Restore(state);
            }
        }

        private void MeasureInk(string text, Font font, out float top, out float height)
        {
            // font.FontFamily belongs to the font (do not dispose it - see the constructor).
            using (var path = new GraphicsPath())
            {
                path.AddString(text, font.FontFamily, (int)font.Style, font.Size, new PointF(0f, 0f), _format);
                RectangleF bounds = path.GetBounds();
                if (bounds.Height > 0f)
                {
                    top = bounds.Top;
                    height = bounds.Height;
                }
                else
                {
                    top = 0f;
                    height = font.Size;
                }
            }
        }

        private static TrainRowView RowAt(TrainRowView[] rows, int index)
        {
            return rows != null && index >= 0 && index < rows.Length ? rows[index] : null;
        }

        // -------------------------------------------------------------------------------------------------
        // Bitmap -> BGR Mat (in memory, no file)
        // -------------------------------------------------------------------------------------------------

        private OpenCvSharp.Mat ToMat()
        {
            BitmapData data = _bitmap.LockBits(new Rectangle(0, 0, _width, _height),
                ImageLockMode.ReadOnly, PixelFormat.Format24bppRgb);
            try
            {
                // Format24bppRgb is B,G,R in memory = OpenCV's BGR. Clone() copies it (honouring the stride) into a Mat
                // that owns its memory, so the bitmap can be reused for the next frame.
                using (OpenCvSharp.Mat view = OpenCvSharp.Mat.FromPixelData(
                    _height, _width, OpenCvSharp.MatType.CV_8UC3, data.Scan0, data.Stride))
                {
                    return view.Clone();
                }
            }
            finally
            {
                _bitmap.UnlockBits(data);
            }
        }

        // -------------------------------------------------------------------------------------------------
        // Fonts
        // -------------------------------------------------------------------------------------------------

        private static Font CreateFont(string[] preferredFamilies, float pixelSize, bool monospaceFallback)
        {
            string installed = null;
            using (var fonts = new InstalledFontCollection())
            {
                foreach (string wanted in preferredFamilies)
                {
                    foreach (FontFamily candidate in fonts.Families)
                    {
                        if (string.Equals(candidate.Name, wanted, StringComparison.OrdinalIgnoreCase))
                        {
                            installed = candidate.Name;
                            break;
                        }
                    }
                    if (installed != null)
                        break;
                }
            }

            if (installed != null)
            {
                using (var family = new FontFamily(installed))
                {
                    FontStyle style = family.IsStyleAvailable(FontStyle.Bold) ? FontStyle.Bold : FontStyle.Regular;
                    return new Font(family, pixelSize, style, GraphicsUnit.Pixel);
                }
            }

            using (FontFamily generic = monospaceFallback ? FontFamily.GenericMonospace : FontFamily.GenericSansSerif)
            {
                FontStyle style = generic.IsStyleAvailable(FontStyle.Bold) ? FontStyle.Bold : FontStyle.Regular;
                return new Font(generic, pixelSize, style, GraphicsUnit.Pixel);
            }
        }

        public void Dispose()
        {
            if (_disposed)
                return;
            _disposed = true;

            _bitmap.Dispose();
            _latinFont.Dispose();
            _indicFont.Dispose();
            _format.Dispose();
        }
    }
}