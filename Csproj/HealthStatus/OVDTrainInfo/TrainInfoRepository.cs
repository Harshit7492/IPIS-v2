using System;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.Globalization;
using System.Threading;
using Helper;

namespace IPISv2.HealthStatus.OVDTrainInfo
{
    /// <summary>
    /// Loads everything a TRAININFO item needs, ONCE per playback, on the calling (background) thread:
    ///   dbo.USP_GET_LIVE_DATA_OVD  result set 1 = trains, result set 2 = board configuration
    ///   OVDLINECOLORS              the board's colour configuration
    /// Never call this from a paint/render path.
    /// </summary>
    internal static class TrainInfoRepository
    {
        public const string ProcedureName = "dbo.USP_GET_LIVE_DATA_OVD";
        public const string ColorTable = "OVDLINECOLORS";

        private const int MaxTrains = 500;      // safety cap, a board never shows this many
        private const int MaxColorRows = 50;

        /// <summary>
        /// Optional hook: add parameters to the procedure call (for example a board IP or platform) if your
        /// USP_GET_LIVE_DATA_OVD takes any. The supplied description lists none, so it is called without parameters.
        /// </summary>
        public static Action<SqlCommand> ConfigureProcedureCommand;

        public static TrainInfoSnapshot Load(CancellationToken token)
        {
            var snapshot = new TrainInfoSnapshot();

            using (var connection = new SqlConnection(Config._dbSelfConnection))
            {
                connection.Open();
                token.ThrowIfCancellationRequested();

                ReadLiveData(connection, snapshot, token);
                token.ThrowIfCancellationRequested();

                // The colours must never stop the table: a failure here falls back to the default palette.
                try
                {
                    snapshot.Palette = ReadPalette(connection, token);
                }
                catch (OperationCanceledException)
                {
                    throw;
                }
                catch (Exception ex)
                {
                    snapshot.Palette = TrainInfoPalette.CreateDefault("defaults (" + ColorTable + " unreadable)");
                    snapshot.Warnings.Add(ColorTable + ": " + ex.Message);
                }
            }

            return snapshot;
        }

        // -------------------------------------------------------------------------------------------------
        // Procedure: two result sets
        // -------------------------------------------------------------------------------------------------

        private static void ReadLiveData(SqlConnection connection, TrainInfoSnapshot snapshot, CancellationToken token)
        {
            using (var command = new SqlCommand(ProcedureName, connection))
            {
                command.CommandType = CommandType.StoredProcedure;
                command.CommandTimeout = 30;
                if (ConfigureProcedureCommand != null)
                    ConfigureProcedureCommand(command);

                // Cancelling the playlist cancels a running query as well.
                using (token.Register(() => SafeCancel(command)))
                {
                    try
                    {
                        using (SqlDataReader reader = command.ExecuteReader())
                        {
                            ReadTrains(reader, snapshot, token);

                            if (reader.NextResult())
                                ReadSettings(reader, snapshot);
                            else
                                snapshot.Warnings.Add(ProcedureName + " returned no second result set (board configuration).");
                        }
                    }
                    catch (SqlException) when (token.IsCancellationRequested)
                    {
                        throw new OperationCanceledException(token);
                    }
                }
            }
        }

        private static void ReadTrains(SqlDataReader reader, TrainInfoSnapshot snapshot, CancellationToken token)
        {
            var columns = new ColumnMap(reader);

            if (!columns.Has("TNO"))
                throw new InvalidOperationException(ProcedureName + " result set 1 has no TNO column.");

            foreach (string name in new[] { "TNE", "TNH", "TNR", "SAT", "SDT", "StatusColour",
                                            "STATUS_HINDI_DISPLAY", "STATUS_REGIONAL_DISPLAY", "PNO", "STA" })
            {
                if (!columns.Has(name))
                    snapshot.Warnings.Add("result set 1: column " + name + " not returned");
            }

            while (reader.Read())
            {
                token.ThrowIfCancellationRequested();
                if (snapshot.Rows.Count >= MaxTrains)
                    break;

                string tno = columns.Text(reader, "TNO");
                if (tno.Length == 0)
                    continue; // a row without a train number cannot be shown

                var row = new TrainInfoRow
                {
                    Tno = tno,
                    Tne = columns.Text(reader, "TNE"),
                    Tnh = columns.Text(reader, "TNH"),
                    Tnr = columns.Text(reader, "TNR"),
                    Adf = columns.Text(reader, "ADF"),
                    Sat = columns.Text(reader, "SAT"),
                    Sdt = columns.Text(reader, "SDT"),
                    StatusColour = columns.Text(reader, "StatusColour"),
                    StatusHindi = columns.Text(reader, "STATUS_HINDI_DISPLAY"),
                    StatusRegional = columns.Text(reader, "STATUS_REGIONAL_DISPLAY"),
                    Pno = NormalizePlatform(columns.Text(reader, "PNO")),
                    Sta = columns.Text(reader, "STA"),
                    Ccd = columns.Text(reader, "CCD"),
                    Col = columns.Text(reader, "COL")
                };

                snapshot.Rows.AddRange(TrainInfoText.ExpandMerged(row));
            }
        }

        private static string NormalizePlatform(string value)
        {
            if (string.IsNullOrWhiteSpace(value))
                return string.Empty;

            value = value.Trim().ToUpperInvariant();

            if (value.Length > 3)
                return string.Empty;

            foreach (char c in value)
            {
                if (!char.IsLetterOrDigit(c))
                    return string.Empty;
            }

            return value;
        }

        private static void ReadSettings(SqlDataReader reader, TrainInfoSnapshot snapshot)
        {
            var columns = new ColumnMap(reader);
            if (!reader.Read())
            {
                snapshot.Warnings.Add(ProcedureName + " result set 2 (board configuration) is empty.");
                return;
            }

            var settings = snapshot.Settings;
            settings.Loaded = true;
            settings.Intensity = columns.Text(reader, "INT");
            settings.Dto = columns.Text(reader, "DTO");
            settings.Chr = columns.Text(reader, "CHR");
            settings.Eff = columns.Text(reader, "EFF");
            settings.Spd = columns.Text(reader, "SPD");
            settings.Tod = columns.Text(reader, "TOD");
            settings.Rst = columns.Text(reader, "RST");
            settings.Lang = columns.Text(reader, "LANG");

            double pto;
            if (double.TryParse(columns.Text(reader, "PTO"), NumberStyles.Float, CultureInfo.InvariantCulture, out pto) &&
                !double.IsNaN(pto) && !double.IsInfinity(pto) && pto > 0)
                settings.Pto = pto;
            else
                snapshot.Warnings.Add("result set 2: PTO missing or not positive");

            if (!columns.Has("LANG"))
                snapshot.Warnings.Add("result set 2: column LANG not returned");
        }

        // -------------------------------------------------------------------------------------------------
        // OVDLINECOLORS
        // -------------------------------------------------------------------------------------------------

        private static TrainInfoPalette ReadPalette(SqlConnection connection, CancellationToken token)
        {
            var rows = new List<Dictionary<string, string>>();

            using (var command = new SqlCommand("SELECT TOP (" + MaxColorRows + ") * FROM " + ColorTable, connection))
            {
                command.CommandTimeout = 30;
                using (token.Register(() => SafeCancel(command)))
                {
                    try
                    {
                        using (SqlDataReader reader = command.ExecuteReader())
                        {
                            var columns = new ColumnMap(reader);
                            while (reader.Read())
                            {
                                var row = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);
                                foreach (string name in columns.Names)
                                    row[name] = columns.Text(reader, name);
                                rows.Add(row);
                            }
                        }
                    }
                    catch (SqlException) when (token.IsCancellationRequested)
                    {
                        throw new OperationCanceledException(token);
                    }
                }
            }

            return TrainInfoPalette.FromRows(rows);
        }

        private static void SafeCancel(SqlCommand command)
        {
            try { command.Cancel(); }
            catch (Exception) { }
        }

        // -------------------------------------------------------------------------------------------------
        // NULL-safe column access by name (a missing column or a NULL becomes an empty string).
        // -------------------------------------------------------------------------------------------------

        private sealed class ColumnMap
        {
            private readonly Dictionary<string, int> _ordinals = new Dictionary<string, int>(StringComparer.OrdinalIgnoreCase);
            private readonly List<string> _names = new List<string>();

            public ColumnMap(IDataRecord record)
            {
                for (int i = 0; i < record.FieldCount; i++)
                {
                    string name = record.GetName(i);
                    if (!_ordinals.ContainsKey(name))
                    {
                        _ordinals[name] = i;
                        _names.Add(name);
                    }
                }
            }

            public IEnumerable<string> Names { get { return _names; } }

            public bool Has(string name) { return _ordinals.ContainsKey(name); }

            public string Text(IDataRecord record, string name)
            {
                int ordinal;
                if (!_ordinals.TryGetValue(name, out ordinal) || record.IsDBNull(ordinal))
                    return string.Empty;

                object value = record.GetValue(ordinal);
                if (value is DateTime)
                    return ((DateTime)value).ToString("yyyy-MM-dd HH:mm:ss", CultureInfo.InvariantCulture);
                if (value is TimeSpan)
                    return ((TimeSpan)value).ToString(@"hh\:mm\:ss", CultureInfo.InvariantCulture);

                string text = Convert.ToString(value, CultureInfo.InvariantCulture);
                return text == null ? string.Empty : text.Trim();
            }


        }
    }
}