CREATE   PROCEDURE [dbo].[USP_SAVE_OR_UPDATE_TRAINMASTER_BULK]
(
    @TrainMasters dbo.TrainMasterUDT READONLY
)
AS
BEGIN
    SET NOCOUNT ON;

    MERGE TRAINMASTER AS T
    USING @TrainMasters AS S
        ON T.TRAIN_NUMBER = S.TRAIN_NUMBER

    WHEN MATCHED THEN
        UPDATE SET
            T.TRAIN_NAME_ENGLISH  = S.TRAIN_NAME_ENGLISH,
             T.TRAIN_NAME_HINDI =CASE 
			 WHEN ISNULL(LTRIM(RTRIM(T.TRAIN_NAME_HINDI)), '') = '' 
			 THEN S.TRAIN_NAME_HINDI
             ELSE T.TRAIN_NAME_HINDI
            END,

        -- Update Regional only if existing value is empty
        T.TRAIN_NAME_REGIONAL = CASE
                WHEN ISNULL(LTRIM(RTRIM(T.TRAIN_NAME_REGIONAL)), '') = ''
                THEN S.TRAIN_NAME_REGIONAL
                ELSE T.TRAIN_NAME_REGIONAL
            END,
            T.ORIGIN_CODE         = S.ORIGIN_CODE,
            T.DESTINATION_CODE    = S.DESTINATION_CODE,
            T.ARRIVAL_TIME        = S.ARRIVAL_TIME,
            T.DEPARTURE_TIME      = S.DEPARTURE_TIME,
            T.PLATFORM_NUMBER     = S.PLATFORM_NUMBER,
            T.RUNNING_DAYS        = S.RUNNING_DAYS,
            T.TRAIN_TYPE          = S.TRAIN_TYPE,
            T.TRAIN_CATEOGARY     = S.TRAIN_CATEOGARY,
            T.VIA1_CODE           = S.VIA1_CODE,
            T.VIA2_CODE           = S.VIA2_CODE,
            T.VIA3_CODE           = S.VIA3_CODE,
            T.VIA4_CODE           = S.VIA4_CODE,
            T.STATUS              = S.STATUS,
            T.PF_END              = S.PF_END,
            T.REGIONAL_BITMAP     = S.REGIONAL_BITMAP,
            T.TRAIN_SORT_TIME     = S.TRAIN_SORT_TIME,
            T.COACH_SEQUENCE      = S.COACH_SEQUENCE

    WHEN NOT MATCHED BY TARGET THEN
        INSERT
        (
            TRAIN_NUMBER,
            TRAIN_NAME_ENGLISH,
            TRAIN_NAME_HINDI,
            TRAIN_NAME_REGIONAL,
            ORIGIN_CODE,
            DESTINATION_CODE,
            ARRIVAL_TIME,
            DEPARTURE_TIME,
            PLATFORM_NUMBER,
            RUNNING_DAYS,
            TRAIN_TYPE,
            TRAIN_CATEOGARY,
            VIA1_CODE,
            VIA2_CODE,
            VIA3_CODE,
            VIA4_CODE,
            STATUS,
            PF_END,
            REGIONAL_BITMAP,
            TRAIN_SORT_TIME,
            COACH_SEQUENCE
        )
        VALUES
        (
            S.TRAIN_NUMBER,
            S.TRAIN_NAME_ENGLISH,
            S.TRAIN_NAME_HINDI,
            S.TRAIN_NAME_REGIONAL,
            S.ORIGIN_CODE,
            S.DESTINATION_CODE,
            S.ARRIVAL_TIME,
            S.DEPARTURE_TIME,
            S.PLATFORM_NUMBER,
            S.RUNNING_DAYS,
            S.TRAIN_TYPE,
            S.TRAIN_CATEOGARY,
            S.VIA1_CODE,
            S.VIA2_CODE,
            S.VIA3_CODE,
            S.VIA4_CODE,
            S.STATUS,
            S.PF_END,
            S.REGIONAL_BITMAP,
            S.TRAIN_SORT_TIME,
            S.COACH_SEQUENCE
        );

END;