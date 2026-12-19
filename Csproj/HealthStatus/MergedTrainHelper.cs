using DataModel;
using System.Text.Json;

namespace IPISv2.HealthStatusReport
{
    /// <summary>What a board needs to know about the second (third ...) train of a MERGE record.</summary>
    internal sealed class MergedTrainInfo
    {
        public string FirstTrainNo = string.Empty;   // number of the train this one is merged with
        public string RegionalWord = string.Empty;   // the regional-language word for "merged" taken from the feed ("" = none)
    }

    /// <summary>
    /// MERGE handling shared by SLDB, MLDB and AGDB (same rule as the TRAININFO board).
    /// The feed packs both trains of a merge into ONE record ("20819#22937", STA = "MERGE#...#...|-VALSAD#..").
    /// <see cref="Expand"/> turns it into one record per train BEFORE TrainStatusProcessor runs:
    ///   first train  -> normal train, shows its times and platform
    ///   second train -> shows "MERGED WITH &lt;first train no&gt;" (text from <see cref="TryGetText"/>)
    /// Records that are not merges are not touched.
    /// </summary>
    internal static class MergedTrainHelper
    {
        private const string FallbackNormalStatus = "RIGHT TIME";   // same normal status BuildFallbackLiveDataFromActiveBoards uses

        public static Dictionary<string, MergedTrainInfo> Expand(LiveDataResponse liveData)
        {
            var merged = new Dictionary<string, MergedTrainInfo>(StringComparer.OrdinalIgnoreCase);
            if (liveData == null || liveData.TrainList == null || liveData.TrainList.Count == 0)
                return merged;

            var expanded = new List<TrainDto>(liveData.TrainList.Count + 2);
            bool changed = false;

            foreach (TrainDto train in liveData.TrainList)
            {
                if (train == null || !IsMergeRecord(train) ||
                    PartAt(train.TNO, 0).Length == 0 || PartAt(train.TNO, 1).Length == 0)
                {
                    expanded.Add(train);
                    continue;
                }

                string firstNo = PartAt(train.TNO, 0);
                string regionalWord = CleanWord(PartAt(train.STA, 2));
                int count = (train.TNO ?? string.Empty).Split('#').Length;

                for (int i = 0; i < count; i++)
                {
                    string number = PartAt(train.TNO, i);
                    if (number.Length == 0)
                        continue;

                    // Copy through JSON so every property of the record is kept, whatever TrainDto contains.
                    TrainDto copy = JsonSerializer.Deserialize<TrainDto>(JsonSerializer.Serialize(train));
                    copy.TNO = number;
                    copy.TNE = PartAt(train.TNE, i);
                    copy.TNH = PartAt(train.TNH, i);
                    copy.TNR = PartAt(train.TNR, i);

                    if (i == 0)
                    {
                        copy.STA = FallbackNormalStatus;     // first train: normal line with times + platform
                    }
                    else
                    {
                        merged[number] = new MergedTrainInfo { FirstTrainNo = firstNo, RegionalWord = regionalWord };
                    }

                    expanded.Add(copy);
                }
                changed = true;
            }

            if (changed)
                liveData.TrainList = expanded;
            return merged;
        }

        public static bool IsMerged(Dictionary<string, MergedTrainInfo> merged, string trainNo)
        {
            return merged != null && merged.Count > 0 && !string.IsNullOrWhiteSpace(trainNo) &&
                   merged.ContainsKey(trainNo.Trim());
        }

        /// <summary>The status text of a merged (second) train in the language: E, H or R.</summary>
        public static bool TryGetText(Dictionary<string, MergedTrainInfo> merged, string trainNo, string language, out string text)
        {
            text = string.Empty;
            if (!IsMerged(merged, trainNo))
                return false;

            MergedTrainInfo info = merged[trainNo.Trim()];

            if (language == "H")
                text = info.FirstTrainNo + " से जुड़ी";
            else if (language == "R" && info.RegionalWord.Length > 0)
                text = info.FirstTrainNo + " - " + info.RegionalWord;   // number first so a long regional word is what gets cut; the word is the feed's own
            else
                text = "MERGED WITH " + info.FirstTrainNo;
            return true;
        }

        private static bool IsMergeRecord(TrainDto train)
        {
            string english = PartAt(train.STA, 0).Split('|')[0].Trim();
            return english.StartsWith("MERGE", StringComparison.OrdinalIgnoreCase);
        }

        // Strict: an empty or missing part stays empty, so one train never borrows another's name.
        private static string PartAt(string packed, int index)
        {
            string[] parts = (packed ?? string.Empty).Split('#');
            return index >= 0 && index < parts.Length ? parts[index].Trim() : string.Empty;
        }

        private static string CleanWord(string packedPart)
        {
            string word = (packedPart ?? string.Empty).Split('|')[0].Trim();
            return word.TrimEnd('.', '।', ' ');
        }
    }
}
