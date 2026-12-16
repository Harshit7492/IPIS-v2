using System;
using System.Collections.Generic;
using System.Drawing;
using System.Globalization;

namespace IPISv2.HealthStatus.OVDTrainInfo
{
    // =====================================================================================================
    // Data models for the TRAININFO playlist item (VDB + AVDB).
    // Filled by TrainInfoRepository from dbo.USP_GET_LIVE_DATA_OVD (two result sets) and OVDLINECOLORS.
    // Every text field is trimmed and never null, so the display code never has to null-check.
    // =====================================================================================================

    /// <summary>One train: a row of result set 1.</summary>
    internal sealed class TrainInfoRow
    {
        public string Tno = string.Empty;             // TNO  train number
        public string Tne = string.Empty;             // TNE  English train name
        public string Tnh = string.Empty;             // TNH  Hindi train name
        public string Tnr = string.Empty;             // TNR  regional train name
        public string Adf = string.Empty;             // ADF  arrival/departure indicator: read, but NEVER rendered
        public string Sat = string.Empty;             // SAT  scheduled arrival time
        public string Sdt = string.Empty;             // SDT  scheduled departure time
        public string StatusColour = string.Empty;    // StatusColour  colour of this train's status text
        public string StatusHindi = string.Empty;     // STATUS_HINDI_DISPLAY
        public string StatusRegional = string.Empty;  // STATUS_REGIONAL_DISPLAY
        public string Pno = string.Empty;             // PNO  platform number
        public string Sta = string.Empty;             // STA  train status (English; may be '#'-packed)
        public string Ccd = string.Empty;             // CCD  coach composition data (not rendered)
        public string Col = string.Empty;             // COL  legacy per-train colour name (not used, see notes)
        public string MergedWith = string.Empty;      // set on the 2nd train of a MERGE row: the 1st train's number
    }

    /// <summary>Result set 2: the board configuration. Only PTO and LANG drive the playback.</summary>
    internal sealed class TrainInfoSettings
    {
        public bool Loaded;                           // false when the procedure returned no second result set / row
        public double Pto;                            // PTO  seconds one complete table is shown (0 = not provided)
        public string Lang = string.Empty;            // LANG languages, e.g. "E#H#R" (see TrainInfoText.ParseLanguages)
        public string Intensity = string.Empty;       // INT
        public string Dto = string.Empty;             // DTO
        public string Chr = string.Empty;             // CHR
        public string Eff = string.Empty;             // EFF
        public string Spd = string.Empty;             // SPD
        public string Tod = string.Empty;             // TOD
        public string Rst = string.Empty;             // RST
    }

    /// <summary>Everything loaded once per TRAININFO playback.</summary>
    internal sealed class TrainInfoSnapshot
    {
        public readonly List<TrainInfoRow> Rows = new List<TrainInfoRow>();
        public TrainInfoSettings Settings = new TrainInfoSettings();
        public TrainInfoPalette Palette = TrainInfoPalette.CreateDefault("defaults");
        public readonly List<string> Warnings = new List<string>();   // missing columns, unreadable colours, ...
    }

    // =====================================================================================================
    // Colours
    // =====================================================================================================

    internal static class TrainInfoColors
    {
        /// <summary>
        /// Parses "#00FF40", "#0F4", "0x00FF40", "00FF40", "Aqua", "Dark Green", "0,255,64".
        /// Returns false (and Color.Empty) for anything else, so the caller can use a safe default.
        /// </summary>
        public static bool TryParse(string text, out Color color)
        {
            color = Color.Empty;
            if (string.IsNullOrWhiteSpace(text))
                return false;

            string s = text.Trim();

            if (s.StartsWith("#", StringComparison.Ordinal))
                return TryParseHex(s.Substring(1), out color);
            if (s.StartsWith("0x", StringComparison.OrdinalIgnoreCase))
                return TryParseHex(s.Substring(2), out color);

            if (s.IndexOf(',') > 0)
            {
                string[] parts = s.Split(',');
                int r, g, b;
                if (parts.Length == 3 &&
                    int.TryParse(parts[0].Trim(), NumberStyles.Integer, CultureInfo.InvariantCulture, out r) &&
                    int.TryParse(parts[1].Trim(), NumberStyles.Integer, CultureInfo.InvariantCulture, out g) &&
                    int.TryParse(parts[2].Trim(), NumberStyles.Integer, CultureInfo.InvariantCulture, out b) &&
                    r >= 0 && r <= 255 && g >= 0 && g <= 255 && b >= 0 && b <= 255)
                {
                    color = Color.FromArgb(255, r, g, b);
                    return true;
                }
                return false;
            }

            Color named = Color.FromName(s.Replace(" ", string.Empty));
            if (named.IsKnownColor && !named.IsSystemColor)
            {
                color = Color.FromArgb(255, named.R, named.G, named.B);
                return true;
            }

            // Bare hex without '#', e.g. "00FF40" (checked after names so real names always win).
            if (s.Length == 6)
                return TryParseHex(s, out color);

            return false;
        }

        /// <summary>Parse with a fallback (invalid or missing value -> fallback).</summary>
        public static Color Parse(string text, Color fallback)
        {
            Color c;
            return TryParse(text, out c) ? c : fallback;
        }

        private static bool TryParseHex(string hex, out Color color)
        {
            color = Color.Empty;
            if (hex == null)
                return false;
            hex = hex.Trim();

            foreach (char ch in hex)
            {
                bool isHex = (ch >= '0' && ch <= '9') || (ch >= 'a' && ch <= 'f') || (ch >= 'A' && ch <= 'F');
                if (!isHex)
                    return false;
            }

            if (hex.Length == 3)
                hex = new string(new[] { hex[0], hex[0], hex[1], hex[1], hex[2], hex[2] });
            if (hex.Length == 8)
                hex = hex.Substring(2); // AARRGGBB: the alpha is ignored, LEDs are always opaque
            if (hex.Length != 6)
                return false;

            int rgb;
            if (!int.TryParse(hex, NumberStyles.HexNumber, CultureInfo.InvariantCulture, out rgb))
                return false;

            color = Color.FromArgb(255, (rgb >> 16) & 0xFF, (rgb >> 8) & 0xFF, rgb & 0xFF);
            return true;
        }
    }

    /// <summary>
    /// The colour of every part of the table. Defaults are the values currently configured on the boards
    /// (used only for a role the database does not supply).
    /// </summary>
    internal sealed class TrainInfoPalette
    {
        public Color HorizontalLine = Color.FromArgb(255, 0, 255, 255);   // Aqua   - horizontal cell borders
        public Color VerticalLine = Color.FromArgb(255, 0, 0, 255);       // Blue   - vertical cell borders
        public Color Background = Color.FromArgb(255, 0, 0, 0);           // Black  - table background
        public Color MessageLine = Color.FromArgb(255, 0x00, 0x80, 0x40); // #008040 - status / message text
        public Color TrainNo = Color.FromArgb(255, 255, 255, 0);          // Yellow
        public Color TrainName = Color.FromArgb(255, 0x00, 0xFF, 0x40);   // #00FF40
        public Color TrainTime = Color.FromArgb(255, 255, 255, 0);        // Yellow - arrival and departure
        public Color TrainPf = Color.FromArgb(255, 255, 255, 0);          // Yellow - platform

        /// <summary>Where the colours came from, shown in the status line (so a wrong table is easy to diagnose).</summary>
        public string Source = "defaults";
        /// <summary>How many of the 8 roles were really read from the database.</summary>
        public int RolesFromDatabase;

        public static TrainInfoPalette CreateDefault(string source)
        {
            return new TrainInfoPalette { Source = source };
        }

        // -----------------------------------------------------------------------------------------
        // OVDLINECOLORS has no schema in the supplied files, so the rows are matched by NAME, not by
        // fixed column names. Two layouts are understood:
        //   wide     : one row, one column per role      (e.g. a column called "HorizontalLineColor")
        //   key/value: one row per role                  (e.g. Name = "Horizontal Line", Color = "Aqua")
        // Anything that cannot be matched keeps its default. See the delivery notes: confirm the real
        // column names and replace this matching by exact names if you prefer.
        // -----------------------------------------------------------------------------------------

        private const int RoleCount = 8;
        // Order: horizontal, vertical, background, message, train no, train name, train time, train PF.
        private static readonly string[][] RoleKeys =
        {
            new[] { "HORIZ", "HORZ", "HLINE" },
            new[] { "VERT", "VLINE" },
            new[] { "BACKGR", "BKGR", "BGCOL", "BACKCOL" },
            new[] { "MESSAGE", "MSG" },
            new[] { "TRAINNO", "TRAINNUM", "TRNO" },
            new[] { "TRAINNAME", "TRNAME" },
            new[] { "TRAINTIME", "TRTIME" },
            new[] { "TRAINPF", "TRAINPLATFORM", "TRPF", "PLATFORM" }
        };

        /// <summary>Builds a palette from raw table rows (column name -> text). Unmatched roles keep their default.</summary>
        public static TrainInfoPalette FromRows(IList<Dictionary<string, string>> rows)
        {
            var palette = CreateDefault("defaults (OVDLINECOLORS returned no rows)");
            if (rows == null || rows.Count == 0)
                return palette;

            var found = new Color[RoleCount];
            var have = new bool[RoleCount];

            // 1) wide layout: the column NAME says which role it is (first row).
            foreach (KeyValuePair<string, string> cell in rows[0])
            {
                string columnName = Normalize(cell.Key);
                for (int role = 0; role < RoleCount; role++)
                {
                    Color c;
                    if (!have[role] && Matches(columnName, role) && TrainInfoColors.TryParse(cell.Value, out c))
                    {
                        found[role] = c;
                        have[role] = true;
                    }
                }
            }

            // 2) key/value layout: a cell TEXT says which role it is, another cell of the same row holds the colour.
            foreach (Dictionary<string, string> row in rows)
            {
                foreach (KeyValuePair<string, string> labelCell in row)
                {
                    string label = Normalize(labelCell.Value);
                    if (label.Length == 0)
                        continue;

                    for (int role = 0; role < RoleCount; role++)
                    {
                        if (have[role] || !Matches(label, role))
                            continue;

                        Color c;
                        if (TryFindColour(row, labelCell.Key, out c))
                        {
                            found[role] = c;
                            have[role] = true;
                        }
                    }
                }
            }

            int resolved = 0;
            for (int role = 0; role < RoleCount; role++)
                if (have[role]) resolved++;

            if (have[0]) palette.HorizontalLine = found[0];
            if (have[1]) palette.VerticalLine = found[1];
            if (have[2]) palette.Background = found[2];
            if (have[3]) palette.MessageLine = found[3];
            if (have[4]) palette.TrainNo = found[4];
            if (have[5]) palette.TrainName = found[5];
            if (have[6]) palette.TrainTime = found[6];
            if (have[7]) palette.TrainPf = found[7];

            palette.RolesFromDatabase = resolved;
            palette.Source = resolved == 0
                ? "defaults (OVDLINECOLORS read, no colour role recognised)"
                : "OVDLINECOLORS " + resolved + "/" + RoleCount + " roles";
            return palette;
        }

        private static bool Matches(string normalizedText, int role)
        {
            foreach (string key in RoleKeys[role])
                if (normalizedText.IndexOf(key, StringComparison.Ordinal) >= 0)
                    return true;
            return false;
        }

        // The colour of a key/value row: prefer a column that is called colour/value, otherwise any other cell that parses.
        private static bool TryFindColour(Dictionary<string, string> row, string labelColumn, out Color color)
        {
            foreach (KeyValuePair<string, string> cell in row)
            {
                if (cell.Key == labelColumn) continue;
                string name = Normalize(cell.Key);
                if ((name.Contains("COLOR") || name.Contains("COLOUR") || name.Contains("VALUE")) &&
                    TrainInfoColors.TryParse(cell.Value, out color))
                    return true;
            }
            foreach (KeyValuePair<string, string> cell in row)
            {
                if (cell.Key == labelColumn) continue;
                if (IsAllDigits(cell.Value)) continue; // an id / number column, not a colour
                if (TrainInfoColors.TryParse(cell.Value, out color))
                    return true;
            }
            color = Color.Empty;
            return false;
        }

        private static bool IsAllDigits(string text)
        {
            if (string.IsNullOrWhiteSpace(text))
                return false;
            foreach (char ch in text.Trim())
                if (!char.IsDigit(ch))
                    return false;
            return true;
        }

        private static string Normalize(string text)
        {
            if (string.IsNullOrEmpty(text))
                return string.Empty;
            var sb = new System.Text.StringBuilder(text.Length);
            foreach (char ch in text)
                if (char.IsLetterOrDigit(ch))
                    sb.Append(char.ToUpperInvariant(ch));
            return sb.ToString();
        }
    }
}