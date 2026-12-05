
CREATE   PROCEDURE [dbo].[USP_ADD_LOGCOACHSEQUENCE]
    @USER_NAME NVARCHAR(100),
    @USER_TYPE NVARCHAR(50),
    @TRAIN_NUMBER NVARCHAR(20),
    @CGDB_SEND_DATA INT,
    @TRAIN_DATE DATETIME = NULL,
	@VENDOR_NAME NVARCHAR(80)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @InsertedId INT;

    INSERT INTO [dbo].[LOGCOACHSEQUENCE]
    (
        [LOG_DATE],
        [USER_NAME],
        [USER_TYPE],
        [TRAIN_NUMBER],
        [TRAIN_NAME_ENGLISH],
        [COACH_SEQUENCE],
        [PLATFORM_NUMBER],
        [SUCCESS_IDS],
        [FAILED_IDS],
        [TRAIN_DATE],
		[VENDOR_NAME],
        [DATA_STATUS]
    )
    SELECT
        GETDATE(),
        @USER_NAME,
        @USER_TYPE,
        T.TRAIN_NUMBER,
        T.TRAIN_NAME_ENGLISH,
        T.COACH_SEQUENCE,
        T.ACTUAL_PLATFORM_NUMBER,

        CASE
            WHEN @CGDB_SEND_DATA = 1
            THEN B.BOARD_NAME
            ELSE NULL
        END AS SUCCESS_IDS,

        CASE
            WHEN @CGDB_SEND_DATA = 0
            THEN B.BOARD_NAME
            ELSE NULL
        END AS FAILED_IDS,

        ISNULL(@TRAIN_DATE, GETDATE()),
		@VENDOR_NAME,

        CASE
            WHEN @CGDB_SEND_DATA = 1
            THEN N'Send'
            ELSE N'Removed'
        END AS DATA_STATUS

    FROM [dbo].[TRAINUPDATEDDATA] T

    OUTER APPLY
    (
        SELECT TOP 1
            BS.BOARD_NAME
        FROM [dbo].[BOARDSETTING] BS
        WHERE BS.PF_NO = T.ACTUAL_PLATFORM_NUMBER
          AND BS.IsActive = 1
          AND UPPER(LTRIM(RTRIM(BS.BOARD_NAME))) =
              'COACH GUIDENCE DISPLAY BOARD'
    ) B

    WHERE T.TRAIN_NUMBER = @TRAIN_NUMBER;

    SET @InsertedId = SCOPE_IDENTITY();

    SELECT @InsertedId AS Id;
END