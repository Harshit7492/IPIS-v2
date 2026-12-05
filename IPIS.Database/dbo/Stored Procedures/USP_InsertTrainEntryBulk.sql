CREATE   PROCEDURE [dbo].[USP_InsertTrainEntryBulk]
(
    @TrainRawList dbo.TrainRawTableType READONLY
)
AS
BEGIN
    SET NOCOUNT ON;

    ;WITH Resolved AS
    (
        SELECT
            r.TrainNumber,
            TrainNameEnglish  = ISNULL(NULLIF(LTRIM(RTRIM(tm.TRAIN_NAME_ENGLISH)), ''), r.TrainName),
            Origin            = ISNULL(tm.ORIGIN_CODE, r.Src),
            Destination       = ISNULL(tm.DESTINATION_CODE, r.Dstn),
            VIA1_CODE         = tm.VIA1_CODE,
            VIA2_CODE         = tm.VIA2_CODE,
            VIA3_CODE         = tm.VIA3_CODE,
            VIA4_CODE         = tm.VIA4_CODE,
            ArrTime           = NULLIF(r.ArrTime, ''),
            DepTime           = NULLIF(r.DepTime, ''),
            SArrTime          = NULLIF(r.SArrTime, ''),
            SDepTime          = NULLIF(r.SDepTime, ''),
            PfNo              = ISNULL(NULLIF(r.PfNo, ''), '-'),
            r.Status,
            r.ShortTime,
            r.TrainStatus,
            r.TrainType,
            LateStatus        = ISNULL(NULLIF(r.LateStatus, ''), '00:00'),
            r.TadbSend,
            r.CoachPosition,
            Platformend       = ISNULL(tm.PF_END, 'UP'),
            r.TrainCategory,
            r.ADFlag,
            r.StnSrNo,
            STD               = NULLIF(r.SDepTime, '')
        FROM @TrainRawList r
        LEFT JOIN dbo.TRAINMASTER tm ON tm.TRAIN_NUMBER = r.TrainNumber
    )
    MERGE dbo.TRAINUPDATEDDATA AS target
    USING (
        SELECT *
        FROM Resolved r
        WHERE NOT EXISTS (
            SELECT 1 FROM [dbo].[TRAIN_MASK] tm 
            WHERE tm.TRAIN_NO = r.TrainNumber
        )
    ) AS src
    ON target.TRAIN_NUMBER = src.TrainNumber
    WHEN MATCHED THEN
        UPDATE SET
            target.TRAIN_NAME_ENGLISH      = src.TrainNameEnglish,
            target.ORIGIN_CODE             = src.Origin,
            target.DESTINATION_CODE        = src.Destination,
            target.VIA1_CODE               = src.VIA1_CODE,
            target.VIA2_CODE               = src.VIA2_CODE,
            target.VIA3_CODE               = src.VIA3_CODE,
            target.VIA4_CODE               = src.VIA4_CODE,
            target.ACTUAL_ARRIVAL_TIME     = src.ArrTime,
            target.ACTUAL_DEPARTURE_TIME   = src.DepTime,
            target.SCHEDULE_ARRIVAL_TIME   = src.SArrTime,
            target.SCHEDULE_DEPARTURE_TIME = src.SDepTime,
            target.ACTUAL_PLATFORM_NUMBER  = src.PfNo,
            target.TRAIN_STATUS_CODE       = src.Status,
            target.TRAIN_SORT_TIME         = src.ShortTime,
            target.TRAIN_STATUS_ENGLISH    = src.TrainStatus,
            target.TRAIN_TYPE              = src.TrainType,
            target.LATE                    = src.LateStatus,
            target.COACH_SEQUENCE          = src.CoachPosition,
            target.TRAIN_CATEOGARY         = src.TrainCategory,
            target.stnSrNo                 = src.StnSrNo,
            target.STD                     = src.STD
    WHEN NOT MATCHED THEN
        INSERT (TRAIN_NUMBER, TRAIN_NAME_ENGLISH,
                ORIGIN_CODE, DESTINATION_CODE, VIA1_CODE, VIA2_CODE, VIA3_CODE, VIA4_CODE,
                ACTUAL_ARRIVAL_TIME, ACTUAL_DEPARTURE_TIME, SCHEDULE_ARRIVAL_TIME, SCHEDULE_DEPARTURE_TIME,
                SCHEDULE_PLATFORM_NUMBER, ACTUAL_PLATFORM_NUMBER, TRAIN_STATUS_CODE, TRAIN_SORT_TIME,
                TRAIN_DATE, TRAIN_STATUS_ENGLISH, TRAIN_TYPE, LATE, TADB_SEND_DATA, COACH_SEQUENCE,
                PLATFORM_END, TRAIN_CATEOGARY, CGDB_SEND_DATA, ADFlag, stnSrNo, STD)
        VALUES (src.TrainNumber, src.TrainNameEnglish,
                src.Origin, src.Destination, src.VIA1_CODE, src.VIA2_CODE, src.VIA3_CODE, src.VIA4_CODE,
                src.ArrTime, src.DepTime, src.SArrTime, src.SDepTime,
                src.PfNo, src.PfNo, src.Status, src.ShortTime,
                src.ShortTime, src.TrainStatus, src.TrainType, src.LateStatus, src.TadbSend, src.CoachPosition,
                src.Platformend, src.TrainCategory, 0, src.ADFlag, src.StnSrNo, src.STD);
END;