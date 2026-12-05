

CREATE     PROCEDURE [dbo].[USP_GET_LIVE_DATA_AVDB]
    @PlatformNo NVARCHAR(10) = NULL,      -- device PF; NULL / '' / '0' / 'ALL' = all platforms
    @DeviceIP   NVARCHAR(50) = NULL       -- device IP, to pick this board's BOARDSETTING row
AS
BEGIN
    SET NOCOUNT ON;

    -------------------------------------------------------------------
    -- Platform filter
    -------------------------------------------------------------------
    DECLARE @PF NVARCHAR(10) = NULLIF(LTRIM(RTRIM(@PlatformNo)), '');
    IF UPPER(@PF) IN (N'0', N'ALL') SET @PF = NULL;

    DECLARE @IP NVARCHAR(50) = NULLIF(LTRIM(RTRIM(@DeviceIP)), '');

    -------------------------------------------------------------------
    -- This board's language (VDB row), default English
    -------------------------------------------------------------------
    DECLARE @Language NVARCHAR(20);

    SELECT TOP (1) @Language = BS.LANGUAGES
    FROM BOARDSETTING BS WITH (NOLOCK)
    WHERE (@IP IS NOT NULL AND BS.BOARD_IP = @IP)
       OR BS.BOARD_NAME = N'Advance Video Display Board'
    ORDER BY CASE WHEN @IP IS NOT NULL AND BS.BOARD_IP = @IP THEN 0 ELSE 1 END;

    IF @Language IS NULL SET @Language = N'English';

    -------------------------------------------------------------------
    -- Result set 1: trains
    -------------------------------------------------------------------
    SELECT
        T.TRAIN_NUMBER                              AS TNO,
        T.TRAIN_NAME_ENGLISH                        AS TNE,
        ISNULL(T.TRAIN_NAME_HINDI, N'')             AS TNH,
        ISNULL(T.TRAIN_NAME_REGIONAL, N'')          AS TNR,
        ISNULL(T.TRAIN_STATUS_CODE, N'')            AS ADF,

        FORMAT(T.ACTUAL_ARRIVAL_TIME,   'HH:mm')  AS SAT,
        FORMAT(T.ACTUAL_DEPARTURE_TIME, 'HH:mm')  AS SDT,
        ISNULL(TSC.StatusColour, N'')               AS StatusColour,
        ISNULL(TSC.STATUS_HINDI_DISPLAY, N'')       AS STATUS_HINDI_DISPLAY,
        ISNULL(TSC.STATUS_REGIONAL_DISPLAY, N'')    AS STATUS_REGIONAL_DISPLAY,
        T.ACTUAL_PLATFORM_NUMBER                    AS PNO,

        -- Status text in the format TrainStatusProcessor parses
        CASE
            WHEN T.TRAIN_STATUS_ENGLISH = N'CANCELLED' THEN
                CONCAT(ISNULL(TSS.STATUS_ENGLISH, T.TRAIN_STATUS_ENGLISH), N'#',
                       ISNULL(TSS.STATUS_HINDI_DISPLAY, N''), N'#',
                       ISNULL(TSS.RegionalStatus, N''))

            WHEN T.TRAIN_STATUS_ENGLISH IN (N'TERMINATED', N'DIVERTED', N'MERGED',N'CHANGE OF SOURCE' ) THEN
                CONCAT(ISNULL(TSS.STATUS_ENGLISH, T.TRAIN_STATUS_ENGLISH), N'#',
                       ISNULL(TSS.STATUS_HINDI_DISPLAY, N''), N'#',
                       ISNULL(TSS.RegionalStatus, N''),
                       CASE WHEN STN.CODE IS NULL THEN N''
                            ELSE CONCAT(N'-',
                                        ISNULL(NULLIF(STN.NAME_E, N''), STN.CODE), N'#',
                                        ISNULL(STN.NAME_H, N''), N'#',
                                        ISNULL(STN.NAME_R, N''))
                       END)

            WHEN T.TRAIN_STATUS_ENGLISH = N'RESCHEDULED' THEN
                CONCAT(ISNULL(TSS.STATUS_ENGLISH, T.TRAIN_STATUS_ENGLISH), N'#',
                       ISNULL(TSS.STATUS_HINDI_DISPLAY, N''), N'#',
                       ISNULL(TSS.RegionalStatus, N''),
                       CASE WHEN NT.NEW_TIME IS NULL THEN N''
                            ELSE CONCAT(N'-', NT.NEW_TIME, N'#', NT.NEW_TIME, N'#', NT.NEW_TIME)
                       END)

            ELSE
                ISNULL(TSS.STA_StatusCode, N'')
        END                                         AS STA,

        -- Coach sequence: same as the TV procedure
        CASE
            WHEN @Language = N'English' THEN (
                SELECT STRING_AGG(S.value, N',') WITHIN GROUP (ORDER BY S.ordinal)
                FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
                      FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S)
            WHEN @Language = N'Hindi' THEN (
                SELECT STRING_AGG(ISNULL(L.LEGEND_HINDI, S.value), N'') WITHIN GROUP (ORDER BY S.ordinal)
                FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
                      FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
                LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)
            WHEN @Language IN (N'Hindi+English', N'English+Hindi') THEN (
                SELECT STRING_AGG(S.value + N'#' + ISNULL(L.LEGEND_HINDI, S.value), N',') WITHIN GROUP (ORDER BY S.ordinal)
                FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
                      FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
                LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)
            ELSE
                REPLACE(T.COACH_SEQUENCE, '-', '#') + N'#'
        END                                         AS CCD,

        (SELECT STRING_AGG(COLORCODE, ',') FROM OVDLINECOLORS) AS COL

    FROM TRAINUPDATEDDATA T

    -- Colour / Hindi / regional display text: status AND code must match (as the TV procedure)
    OUTER APPLY (
        SELECT TOP (1) TS.StatusColour, TS.STATUS_HINDI_DISPLAY, TS.STATUS_REGIONAL_DISPLAY
        FROM TRAINSTATUS TS
        WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH
          AND TS.STATUS_CODE    = T.TRAIN_STATUS_CODE
    ) TSC

    -- Status texts / STA code: matched on the English status only (as the TV procedure)
    OUTER APPLY (
        SELECT TOP (1) TS.STATUS_ENGLISH, TS.STATUS_HINDI_DISPLAY, TS.RegionalStatus, TS.STA_StatusCode
        FROM TRAINSTATUS TS
        WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH
    ) TSS

    -- Station for TERMINATED / DIVERTED (DIV_HELD_TERM_STATION_CODE), MERGED (MERGED_POS)
    OUTER APPLY (
        SELECT
            C.CODE,
            S.STATION_NAME_ENGLISH  AS NAME_E,
            S.STATION_NAME_HINDI    AS NAME_H,
            S.STATION_NAME_REGIONAL AS NAME_R
        FROM (SELECT CODE = CASE
                  WHEN T.TRAIN_STATUS_ENGLISH = N'MERGED'
                       THEN NULLIF(LTRIM(RTRIM(T.MERGED_POS)), N'')
                  ELSE COALESCE(NULLIF(LTRIM(RTRIM(T.DIV_HELD_TERM_STATION_CODE)), N''),
                                NULLIF(LTRIM(RTRIM(T.MERGED_POS)), N''))
              END) C
        OUTER APPLY (SELECT TOP (1) STATION_NAME_ENGLISH, STATION_NAME_HINDI, STATION_NAME_REGIONAL
                     FROM STATION WHERE STATION_CODE = C.CODE) S
        WHERE C.CODE IS NOT NULL
    ) STN

    -- New time for RESCHEDULED: actual arrival for arrivals (ADF 'A'), else actual departure
    OUTER APPLY (
        SELECT NEW_TIME = FORMAT(
            CASE WHEN T.TRAIN_STATUS_CODE = N'A' THEN T.ACTUAL_ARRIVAL_TIME
                 ELSE T.ACTUAL_DEPARTURE_TIME END, 'HH:mm')
    ) NT

    WHERE T.TADB_SEND_DATA = 1
      AND (@PF IS NULL
           OR LTRIM(RTRIM(CAST(T.ACTUAL_PLATFORM_NUMBER AS NVARCHAR(10)))) = @PF)

    ORDER BY T.TRAIN_SORT_TIME;

    -------------------------------------------------------------------
    -- Result set 2: line configuration (this VDB's own row)
    -------------------------------------------------------------------
    SELECT TOP (1)
        BS.Intensity                         AS [INT],
        BS.DelayTime                         AS PTO,
        60                                   AS DTO,
        FS.SIZE                              AS CHR,
        BS.DISPLAY_EFFECT                    AS EFF,
        BS.SCROLLING_SPEED                   AS SPD,
        FORMAT(GETDATE(), 'HH:mm:ss')        AS TOD,
        CASE WHEN ISNULL(BS.RST_Soft_Reset, 0) = 1 THEN 'Y' ELSE 'N' END AS RST,
        REPLACE(REPLACE(REPLACE(REPLACE(@Language, N'English', N'E'), N'Hindi', N'H'), N'Kannada', N'R'), N'+', N'#') AS LANG
    FROM BOARDSETTING BS
    LEFT JOIN FontSize FS ON FS.SIZE_ID = BS.FONT_SIZE
    WHERE (@IP IS NOT NULL AND BS.BOARD_IP = @IP)
       OR BS.BOARD_NAME = N'Advance Video Display Board'
    ORDER BY CASE WHEN @IP IS NOT NULL AND BS.BOARD_IP = @IP THEN 0 ELSE 1 END;

END