using System;
using System.Collections.Generic;
using System.Drawing;
using System.Globalization;
using System.Text;
using System.Text.RegularExpressions;

namespace IPISv2.HealthStatus.OVDTrainInfo
{
    internal enum TrainStatusKind
    {
        Normal,       // times + platform
        Cancelled,    // text only
        TwoPart,      // Terminated At / Diverted / Change of Source: status, then station/route (never times)
        Rescheduled,  // status first, then the times + platform
        TextOnly      // Indefinite Late / Has Arrived ...: text only, never flips
    }

    /// <summary>What one table row shows in one frame. A row with a Status shows that message instead of times/platform.</summary>
    internal sealed class TrainRowView
    {
        public string No = string.Empty;
        public string Name = string.Empty;
        public string Arrival = string.Empty;
        public string Departure = string.Empty;
        public string Platform = string.Empty;

        public string Status = string.Empty;   // non-empty => status row: arrival/departure/platform cells are merged
        public bool FullWidth;                 // message spans ALL columns (used for "no train information")
        public bool IsTicker;                  // scrolling playlist message in the reserved bottom row
        public Color? StatusColor;             // this train's StatusColour, or null => palette.MessageLine

        public bool IsStatusRow { get { return Status.Length > 0; } }

        public string Signature()
        {
            return No + "|" + Name + "|" + Arrival + "|" + Departure + "|" + Platform + "|" + Status + "|" + IsTicker;
        }
    }

    /// <summary>One screen of one language: frame 0 and, when a status flips, frame 1. Null entries are empty rows.</summary>
    internal sealed class TrainInfoPage
    {
        public TrainRowView[] Frame0;
        public TrainRowView[] Frame1;           // null when nothing on this page flips
        public bool HasFlip { get { return Frame1 != null; } }
    }

    /// <summary>
    /// Language, status and text rules for TRAININFO.
    /// Reference: MultilineDisplayBoard.cs (ParseLanguageCodes, FormatTrainLineWithStatus). The helpers MLDB calls
    /// (DisplayTextFormatter, TrainStatusProcessor, TrainDisplayHelper) were not part of the supplied files, so the status
    /// rules below are rebuilt from how MLDB USES them - see the delivery notes.
    /// </summary>
    internal static class TrainInfoText
    {
        public const string English = "E";
        public const string Hindi = "H";
        public const string Regional = "R";

        // true : languages are shown in the order written in LANG (what the task asks for).
        // false: always E -> H -> R, which is what MLDB does (LanguageDisplayOrder).
        public static readonly bool PreserveConfiguredLanguageOrder = true;

        // false: a train without a name in the current language shows an empty name cell (MLDB: "no fallback to English").
        public static readonly bool FallbackToEnglishName = false;

        private static readonly string[] LanguageOrder = { English, Hindi, Regional };
        private static readonly string[] TwoPartPrefixes = { "TERMINATED AT", "DIVERTED VIA", "DIVERTED", "CHANGE OF SOURCE" };

        // -------------------------------------------------------------------------------------------------
        // Playlist type
        // -------------------------------------------------------------------------------------------------

        /// <summary>TRAININFO, TRAIN INFO, TRAIN_INFO, TRAIN-INFO, TRAININFORMATION - any case.</summary>
        public static bool IsTrainInfoType(string advType)
        {
            if (string.IsNullOrWhiteSpace(advType))
                return false;

            var sb = new StringBuilder(advType.Length);
            foreach (char ch in advType)
                if (char.IsLetterOrDigit(ch))
                    sb.Append(char.ToUpperInvariant(ch));

            string t = sb.ToString();
            return t == "TRAININFO" || t == "TRAININFORMATION";
        }

        // -------------------------------------------------------------------------------------------------
        // Languages (same tokens as MLDB.ParseLanguageCodes)
        // -------------------------------------------------------------------------------------------------

        /// <summary>
        /// "E#H#R", "H+E", "Hindi+English+Marathi" -> E / H / R codes. Any language other than English and Hindi is the
        /// regional language. Empty or unusable -> English only.
        /// </summary>
        public static List<string> ParseLanguages(string configured)
        {
            var codes = new List<string>();

            if (!string.IsNullOrWhiteSpace(configured))
            {
                string[] tokens = configured.Split(new[] { '#', '+', ',', '|', ';' }, StringSplitOptions.RemoveEmptyEntries);
                foreach (string raw in tokens)
                {
                    string token = raw.Trim().ToUpperInvariant();
                    string code = null;

                    switch (token)
                    {
                        case "":
                        case "NONE":
                        case "NA":
                        case "N/A":
                        case "0":
                            break;
                        case "E":
                        case "ENG":
                        case "ENGLISH":
                            code = English;
                            break;
                        case "H":
                        case "HIN":
                        case "HINDI":
                            code = Hindi;
                            break;
                        default:
                            if (!token.Contains("SELECT"))
                                code = Regional; // "R", "REGIONAL", "MARATHI", "GUJARATI", ...
                            break;
                    }

                    if (code != null && !codes.Contains(code))
                        codes.Add(code);
                }
            }

            if (!PreserveConfiguredLanguageOrder)
            {
                var ordered = new List<string>();
                foreach (string code in LanguageOrder)
                    if (codes.Contains(code))
                        ordered.Add(code);
                codes = ordered;
            }

            if (codes.Count == 0)
                codes.Add(English);
            return codes;
        }

        // -------------------------------------------------------------------------------------------------
        // Status
        // -------------------------------------------------------------------------------------------------

        /// <summary>
        /// Classifies the ENGLISH status text (MLDB always classifies on English, whatever the display language).
        /// Unknown or normal statuses ("RIGHT TIME", "RUNNING LATE", empty ...) are Normal: the times are shown.
        /// To treat another status text as special, add its keyword here.
        /// </summary>
        public static TrainStatusKind Classify(string englishStatus)
        {
            string s = (englishStatus ?? string.Empty).Trim().ToUpperInvariant();
            if (s.Length == 0)
                return TrainStatusKind.Normal;

            if (s.Contains("CANCEL"))
                return TrainStatusKind.Cancelled;
            if (s.Contains("TERMINAT") || s.Contains("DIVERT") || s.Contains("CHANGE OF SOURCE"))
                return TrainStatusKind.TwoPart;
            if (s.Contains("RESCHED"))
                return TrainStatusKind.Rescheduled;
            if (s.Contains("INDEFINITE") || s.Contains("HAS ARRIVED"))
                return TrainStatusKind.TextOnly;

            return TrainStatusKind.Normal;
        }

        /// <summary>
        /// Splits "TERMINATED AT KOTA JN" into "TERMINATED AT" + "KOTA JN" (also DIVERTED VIA, CHANGE OF SOURCE ...).
        /// Other languages cannot be split by English prefixes: they are split at '#' when the text is packed that way.
        /// </summary>
        public static bool TrySplitTwoPart(string text, out string head, out string tail)
        {
            string t = Sanitize(text);
            head = t;
            tail = string.Empty;
            if (t.Length == 0)
                return false;

            foreach (string prefix in TwoPartPrefixes)
            {
                if (t.StartsWith(prefix, StringComparison.OrdinalIgnoreCase))
                {
                    head = t.Substring(0, prefix.Length);
                    tail = t.Substring(prefix.Length).TrimStart(' ', ':', '-', '.');
                    return tail.Length > 0;
                }
            }

            int hash = t.IndexOf('#');
            if (hash > 0 && hash < t.Length - 1)
            {
                head = t.Substring(0, hash).Trim();
                tail = t.Substring(hash + 1).Trim();
                return head.Length > 0 && tail.Length > 0;
            }

            return false;
        }

        /// <summary>The index-th part of a '#'-packed text; falls back to the first non-empty part.</summary>
        public static string SelectPart(string packed, int index)
        {
            if (string.IsNullOrWhiteSpace(packed))
                return string.Empty;

            string[] parts = packed.Split('#');
            if (index >= 0 && index < parts.Length && parts[index].Trim().Length > 0)
                return Sanitize(parts[index]);

            foreach (string part in parts)
                if (part.Trim().Length > 0)
                    return Sanitize(part);
            return string.Empty;
        }

        // -------------------------------------------------------------------------------------------------
        // Merged trains
        // -------------------------------------------------------------------------------------------------

        /// <summary>
        /// A MERGE record packs both trains into one row ("20819#22937", "PURI OKHA SF EXP#RAJKOT REWA SF").
        /// It becomes one row per train: the first shows the times and platform, the others show
        /// "merged with &lt;first train no&gt;". Any other record is returned unchanged.
        /// </summary>
        public static List<TrainInfoRow> ExpandMerged(TrainInfoRow source)
        {
            var result = new List<TrainInfoRow>();
            string[] numbers = source.Tno.Split('#');

            bool isMerge = SelectPart(source.Sta, 0).StartsWith("MERGE", StringComparison.OrdinalIgnoreCase);
            if (!isMerge || numbers.Length < 2 || PartAt(source.Tno, 0).Length == 0 || PartAt(source.Tno, 1).Length == 0)
            {
                result.Add(source);
                return result;
            }

            string firstNumber = PartAt(source.Tno, 0);

            for (int i = 0; i < numbers.Length; i++)
            {
                if (PartAt(source.Tno, i).Length == 0)
                    continue;

                bool first = i == 0;
                result.Add(new TrainInfoRow
                {
                    Tno = PartAt(source.Tno, i),
                    Tne = PartAt(source.Tne, i),
                    Tnh = PartAt(source.Tnh, i),
                    Tnr = PartAt(source.Tnr, i),
                    Adf = source.Adf,
                    Sat = source.Sat,
                    Sdt = source.Sdt,
                    Pno = source.Pno,
                    Ccd = source.Ccd,
                    Col = source.Col,
                    // The first train carries no status, so it is drawn as a normal row with times.
                    Sta = first ? string.Empty : source.Sta,
                    StatusHindi = first ? string.Empty : source.StatusHindi,
                    StatusRegional = first ? string.Empty : source.StatusRegional,
                    StatusColour = first ? string.Empty : source.StatusColour,
                    MergedWith = first ? string.Empty : firstNumber
                });
            }

            return result;
        }

        // Strict version of SelectPart: an empty or missing part stays empty, so one train never borrows another's name.
        private static string PartAt(string packed, int index)
        {
            string[] parts = (packed ?? string.Empty).Split('#');
            return index < parts.Length ? Sanitize(parts[index]) : string.Empty;
        }

        private static string MergedText(TrainInfoRow t, string language)
        {
            if (language == Hindi)
                return t.MergedWith + " के साथ जोड़ दी गई है";

            if (language == Regional)
            {
                // The regional language varies by station, so reuse the database's own word and add the number.
                string packed = t.StatusRegional.Length > 0 ? t.StatusRegional : PartAt(t.Sta, 2);
                string word = Sanitize(packed.Split('|')[0].Split('#')[0]).TrimEnd('.', ' ');
                if (word.Length > 0 && !string.Equals(word, "MERGE", StringComparison.OrdinalIgnoreCase))
                    return word + " - " + t.MergedWith;
            }

            return "MERGED WITH " + t.MergedWith;
        }

        // -------------------------------------------------------------------------------------------------
        // Text helpers
        // -------------------------------------------------------------------------------------------------

        /// <summary>Trim, collapse white space, drop control characters (zero-width joiners used by Indic scripts stay).</summary>
        public static string Sanitize(string text)
        {
            if (string.IsNullOrEmpty(text))
                return string.Empty;

            var sb = new StringBuilder(text.Length);
            bool lastWasSpace = false;
            foreach (char c in text)
            {
                if (char.IsControl(c) || char.IsWhiteSpace(c))
                {
                    if (!lastWasSpace && sb.Length > 0)
                    {
                        sb.Append(' ');
                        lastWasSpace = true;
                    }
                }
                else
                {
                    sb.Append(c);
                    lastWasSpace = false;
                }
            }
            return sb.ToString().TrimEnd();
        }

        private static readonly Regex ClockRx = new Regex(@"(\d{1,2}):(\d{2})", RegexOptions.Compiled);

        /// <summary>"16:28", "16:28:00", "2026-11-30 16:28:00" -> "16:28". Empty or unreadable -> "--:--" (as MLDB).</summary>
        public static string FormatTime(string raw)
        {
            if (string.IsNullOrWhiteSpace(raw))
                return "--:--";

            string s = raw.Trim();
            TimeSpan ts;
            if (TimeSpan.TryParse(s, CultureInfo.InvariantCulture, out ts) && ts >= TimeSpan.Zero)
                return (ts.Hours).ToString("00", CultureInfo.InvariantCulture) + ":" + ts.Minutes.ToString("00", CultureInfo.InvariantCulture);

            DateTime dt;
            if (DateTime.TryParse(s, CultureInfo.InvariantCulture, DateTimeStyles.None, out dt))
                return dt.ToString("HH:mm", CultureInfo.InvariantCulture);

            Match m = ClockRx.Match(s);
            if (m.Success)
            {
                int hh = int.Parse(m.Groups[1].Value, CultureInfo.InvariantCulture);
                int mm = int.Parse(m.Groups[2].Value, CultureInfo.InvariantCulture);
                if (hh < 24 && mm < 60)
                    return hh.ToString("00", CultureInfo.InvariantCulture) + ":" + mm.ToString("00", CultureInfo.InvariantCulture);
            }

            return "--:--";
        }

        public static bool IsAscii(string text)
        {
            if (string.IsNullOrEmpty(text))
                return true;
            foreach (char c in text)
                if (c > 127)
                    return false;
            return true;
        }

        // -------------------------------------------------------------------------------------------------
        // Per-language pages
        // -------------------------------------------------------------------------------------------------

        /// <summary>
        /// Builds one screen (up to rowSlots trains) in one language: frame 0, and frame 1 when a status flips.
        /// ADF is deliberately not used anywhere: it is neither rendered nor used to pick a time.
        /// </summary>
        public static TrainInfoPage BuildPage(IList<TrainInfoRow> trains, string language, int rowSlots)
        {
            var frame0 = new TrainRowView[rowSlots];
            var frame1 = new TrainRowView[rowSlots];
            bool flip = false;

            for (int i = 0; i < rowSlots && i < trains.Count; i++)
            {
                TrainRowView v0, v1;
                BuildRow(trains[i], language, out v0, out v1);

                frame0[i] = v0;
                frame1[i] = v1 ?? v0;
                if (v1 != null && !string.Equals(v1.Signature(), v0.Signature(), StringComparison.Ordinal))
                    flip = true;
            }

            return new TrainInfoPage { Frame0 = frame0, Frame1 = flip ? frame1 : null };
        }

        /// <summary>A one-row message page, used when the procedure returns no trains.</summary>
        public static TrainRowView[] MessageRows(string message)
        {
            return new[] { new TrainRowView { Status = Sanitize(message), FullWidth = true } };
        }

        private static void BuildRow(TrainInfoRow t, string language, out TrainRowView frame0, out TrainRowView frame1)
        {
            bool isEnglish = language == English;

            string englishStatus = SelectPart(t.Sta, 0);
            TrainStatusKind kind = Classify(englishStatus);
            string languageStatus = StatusFor(t, language, englishStatus);

            Color statusColor;
            Color? statusColour = TrainInfoColors.TryParse(t.StatusColour, out statusColor) ? statusColor : (Color?)null;

            frame0 = NewRow(t, language);
            frame1 = null;

            if (t.MergedWith.Length > 0)
            {
                frame0.Status = MergedText(t, language);
                frame0.StatusColor = statusColour;
                return;
            }

            switch (kind)
            {
                case TrainStatusKind.Cancelled:
                    {
                        // MLDB: a translated text is used when it really is a translation, otherwise the plain word.
                        bool translated = !isEnglish && languageStatus.Length > 3 &&
                                          !string.Equals(languageStatus, englishStatus, StringComparison.OrdinalIgnoreCase);
                        frame0.Status = translated ? languageStatus : "CANCELLED";
                        frame0.StatusColor = statusColour;
                        break;
                    }

                case TrainStatusKind.TwoPart:
                    {
                        string head, tail;
                        if (TrySplitTwoPart(languageStatus, out head, out tail))
                        {
                            frame0.Status = head;                 // first half of the PTO: "TERMINATED AT"
                            frame0.StatusColor = statusColour;

                            frame1 = NewRow(t, language);         // second half: the station / route, never times
                            frame1.Status = tail;
                            frame1.StatusColor = statusColour;
                        }
                        else
                        {
                            frame0.Status = languageStatus.Length > 0 ? languageStatus : englishStatus;
                            frame0.StatusColor = statusColour;
                        }
                        break;
                    }

                case TrainStatusKind.Rescheduled:
                    {
                        frame0.Status = languageStatus.Length > 3 ? languageStatus : "RESCHEDULED";
                        frame0.StatusColor = statusColour;

                        frame1 = NewRow(t, language);             // second half: the times + platform
                        FillTimes(frame1, t);
                        break;
                    }

                case TrainStatusKind.TextOnly:
                    {
                        frame0.Status = languageStatus.Length > 0 ? languageStatus : englishStatus;
                        frame0.StatusColor = statusColour;
                        break;
                    }

                default:
                    FillTimes(frame0, t);
                    break;
            }
        }

        private static TrainRowView NewRow(TrainInfoRow t, string language)
        {
            return new TrainRowView { No = Sanitize(t.Tno), Name = NameFor(t, language) };
        }

        private static void FillTimes(TrainRowView view, TrainInfoRow t)
        {
            view.Arrival = FormatTime(t.Sat);
            view.Departure = FormatTime(t.Sdt);

            string platform = Sanitize(t.Pno);
            view.Platform = platform.Length > 0 ? platform : "-";
        }

        private static string NameFor(TrainInfoRow t, string language)
        {
            string name = language == Hindi ? t.Tnh : language == Regional ? t.Tnr : t.Tne;
            name = Sanitize(name);
            if (name.Length == 0 && FallbackToEnglishName)
                name = Sanitize(t.Tne);
            return name;
        }

        // English: the status itself. Hindi / Regional: the dedicated column, falling back to the English text.
        private static string StatusFor(TrainInfoRow t, string language, string englishStatus)
        {
            string text = language == Hindi ? t.StatusHindi : language == Regional ? t.StatusRegional : string.Empty;
            text = Sanitize(text);
            return text.Length > 0 ? text : englishStatus;
        }
    }
}