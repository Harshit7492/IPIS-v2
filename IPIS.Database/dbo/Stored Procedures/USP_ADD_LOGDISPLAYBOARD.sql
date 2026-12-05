
CREATE   PROCEDURE [dbo].[USP_ADD_LOGDISPLAYBOARD]
    @USER_NAME      NVARCHAR(100),
    @USER_TYPE      NVARCHAR(50),
    @TRAIN_NUMBER   NVARCHAR(20),
    @TADB_SEND_DATA INT,
    @TRAIN_DATE     DATETIME = NULL,
    @VENDOR_NAME    NVARCHAR(80)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        DECLARE @TrainNumberClean NVARCHAR(20) = LTRIM(RTRIM(@TRAIN_NUMBER));

        INSERT INTO [dbo].[LOGDISPLAYBOARD]
        (
            [LOG_DATE],
            [USER_NAME],
            [USER_TYPE],
            [TRAIN_NUMBER],
            [TRAIN_NAME_ENGLISH],
            [ARRIVAL_TIME],
            [DEPARTURE_TIME],
            [TRAIN_STATUS_ENGLISH],
            [PLATFORM_NUMBER],
            [BOARD_NAME],
            [DATA_STATUS],
            [COACH_SEQUENCE],
            [TRAIN_DATE],
            [VENDOR_NAME]
        )
        SELECT
            GETDATE(),
            @USER_NAME,
            @USER_TYPE,
            T.TRAIN_NUMBER,
            T.TRAIN_NAME_ENGLISH,
            T.SCHEDULE_ARRIVAL_TIME,
            T.SCHEDULE_DEPARTURE_TIME,
            T.TRAIN_STATUS_ENGLISH,
            T.ACTUAL_PLATFORM_NUMBER,
            B.BOARD_NAME,
            CASE
                WHEN @TADB_SEND_DATA = 1 THEN 'SENT'
                ELSE 'REMOVED'
            END,
            T.COACH_SEQUENCE,
            ISNULL(@TRAIN_DATE, GETDATE()),
            @VENDOR_NAME

        FROM [dbo].[TRAINUPDATEDDATA] T

        INNER JOIN [dbo].[BOARDSETTING] B
            ON B.IsActive = 1
            AND (
                    -- Match if PF_NO holds a single platform value
                    LTRIM(RTRIM(B.PF_NO)) = LTRIM(RTRIM(CAST(T.ACTUAL_PLATFORM_NUMBER AS NVARCHAR(20))))
                 OR
                    -- Match if PF_NO holds a comma-separated list of platforms
                    ',' + REPLACE(LTRIM(RTRIM(B.PF_NO)), ' ', '') + ','
                        LIKE '%,' + LTRIM(RTRIM(CAST(T.ACTUAL_PLATFORM_NUMBER AS NVARCHAR(20)))) + ',%'
                 OR
                    -- Fallback: match against SELECTED_PF if that's the active platform column
                    LTRIM(RTRIM(B.SELECTED_PF)) = LTRIM(RTRIM(CAST(T.ACTUAL_PLATFORM_NUMBER AS NVARCHAR(20))))
                )

        WHERE LTRIM(RTRIM(T.TRAIN_NUMBER)) = @TrainNumberClean
          AND T.ACTUAL_PLATFORM_NUMBER IS NOT NULL

        -- Exclude Coach Guidance Display Board
        AND UPPER(LTRIM(RTRIM(B.BOARD_NAME))) NOT IN
        (
            'COACH GUIDENCE DISPLAY BOARD',
            'COACH GUIDANCE DISPLAY BOARD'
        );

        -- Return number of inserted log rows
        SELECT @@ROWCOUNT AS Result;

    END TRY

    BEGIN CATCH

        -- Throw actual SQL error back to C#
        THROW;

    END CATCH
END