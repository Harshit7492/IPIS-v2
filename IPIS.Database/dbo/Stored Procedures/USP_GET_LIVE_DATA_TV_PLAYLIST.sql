
CREATE PROCEDURE [dbo].[USP_GET_LIVE_DATA_TV_PLAYLIST]
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @Language  NVARCHAR(100);
    DECLARE @LangCode  NVARCHAR(50);
    DECLARE @IsActive  INT;

    -- Hindi text shown for MERGE status (save this script as UTF-8)
    DECLARE @MergeHindi NVARCHAR(50) = N'जोड़ी गई';

    -- Get language and active flag from BOARDSETTING
    SELECT TOP (1)
        @Language = LANGUAGES,
        @IsActive = ISNULL(IsActive, 0)
    FROM BOARDSETTING WITH (NOLOCK)
    WHERE BOARD_NAME = 'TVD';

    IF @IsActive IS NULL SET @IsActive = 0;
    IF @Language IS NULL SET @Language = 'English';

    -- Map each language to a code: English -> E, Hindi -> H, anything else -> R
    SELECT @LangCode = STRING_AGG(
            CASE
                WHEN LTRIM(RTRIM(S.value)) IN ('E', 'EN', 'ENG', 'English') THEN 'E'
                WHEN LTRIM(RTRIM(S.value)) IN ('H', 'HI', 'HIN', 'Hindi')   THEN 'H'
                ELSE 'R'
            END, '#') WITHIN GROUP (ORDER BY S.ordinal)
    FROM (
        SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
        FROM STRING_SPLIT(REPLACE(REPLACE(@Language, '#', '+'), ',', '+'), '+')
    ) S;

    IF @LangCode IS NULL SET @LangCode = 'E';

    -- ---------------------------------------------------------------
    -- Train rows (unchanged)
    -- ---------------------------------------------------------------
    SELECT
        CASE
            WHEN M.IsMerge = 0 THEN M.OwnNo
            WHEN M.MergedFirst = 1 THEN M.MrgNo + '#' + M.OwnNo
            ELSE M.OwnNo + '#' + M.MrgNo
        END AS TNO,

        CASE
            WHEN M.IsMerge = 0 THEN T.TRAIN_NAME_ENGLISH
            WHEN M.MergedFirst = 1 THEN M.MrgNameE + '#' + M.OwnNameE
            ELSE M.OwnNameE + '#' + M.MrgNameE
        END AS TNE,

        CASE
            WHEN M.IsMerge = 0 THEN ISNULL(T.TRAIN_NAME_HINDI, '')
            WHEN M.MergedFirst = 1 THEN M.MrgNameH + '#' + M.OwnNameH
            ELSE M.OwnNameH + '#' + M.MrgNameH
        END AS TNH,

        CASE
            WHEN M.IsMerge = 0 THEN ISNULL(T.TRAIN_NAME_REGIONAL, '')
            WHEN M.MergedFirst = 1 THEN M.MrgNameR + '#' + M.OwnNameR
            ELSE M.OwnNameR + '#' + M.MrgNameR
        END AS TNR,

        ISNULL(TRAIN_STATUS_CODE, '') AS ADF,

        FORMAT(ACTUAL_ARRIVAL_TIME, 'HH:mm')   AS SAT,
        FORMAT(ACTUAL_DEPARTURE_TIME, 'HH:mm') AS SDT,
        ISNULL(TS.StatusColour, '')            AS StatusColour,

        CASE
            WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE' THEN @MergeHindi
            ELSE ISNULL(TS.STATUS_HINDI_DISPLAY, '')
        END AS STATUS_HINDI_DISPLAY,

        ISNULL(TS.STATUS_REGIONAL_DISPLAY, '') AS STATUS_REGIONAL_DISPLAY,
        ACTUAL_PLATFORM_NUMBER                 AS PNO,

        CONCAT(
            CASE
                WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED','DIVERTED','CANCELLED','MERGE','CHANGE OF SOURCE') THEN
                    ISNULL(
                        (
                            SELECT TOP (1)
                                CONCAT(
                                    ISNULL(TS2.STATUS_ENGLISH, ''), '#',
                                    CASE
                                        WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE' THEN @MergeHindi
                                        ELSE ISNULL(TS2.STATUS_HINDI_DISPLAY, '')
                                    END, '#',
                                    ISNULL(TS2.STATUS_REGIONAL_DISPLAY, '')
                                )
                            FROM TRAINSTATUS TS2
                            WHERE TS2.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH
                        ),
                        CASE
                            WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE' THEN 'MERGE#' + @MergeHindi + '#'
                            ELSE '##'
                        END
                    ) + '|-'
                ELSE
                    ISNULL(
                        (
                            SELECT TOP (1) TS2.STA_StatusCode
                            FROM TRAINSTATUS TS2
                            WHERE TS2.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH
                        ), ''
                    )
            END,
            CASE
                WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED','DIVERTED','CANCELLED','MERGE','CHANGE OF SOURCE') THEN
                    ISNULL(
                        (
                            SELECT TOP (1)
                                CONCAT(
                                    ISNULL(S.STATION_NAME_ENGLISH, ''), '#',
                                    ISNULL(NULLIF(S.STATION_NAME_HINDI, ''),    S.STATION_NAME_ENGLISH), '#',
                                    ISNULL(NULLIF(S.STATION_NAME_REGIONAL, ''), S.STATION_NAME_ENGLISH)
                                )
                            FROM STATION S
                            WHERE S.STATION_CODE = T.DIV_HELD_TERM_STATION_CODE
                        ), '##'
                    )
                ELSE ''
            END
        ) AS STA,

        CASE
            WHEN @Language = 'English' THEN (
                SELECT STRING_AGG(S.value, ',') WITHIN GROUP (ORDER BY S.ordinal)
                FROM (
                    SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
                    FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')
                ) S
            )
            WHEN @Language = 'Hindi' THEN
            (
                SELECT STRING_AGG(ISNULL(L.LEGEND_HINDI, S.value), '')
                    WITHIN GROUP (ORDER BY S.ordinal)
                FROM (
                    SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
                    FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')
                ) S
                LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value
            )
            WHEN @Language IN ('Hindi+English', 'English+Hindi') THEN
            (
                SELECT STRING_AGG(S.value + '#' + ISNULL(L.LEGEND_HINDI, S.value), ',')
                    WITHIN GROUP (ORDER BY S.ordinal)
                FROM (
                    SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
                    FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')
                ) S
                LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value
            )
            ELSE
                REPLACE(T.COACH_SEQUENCE, '-', '#') + '#'
        END AS CCD,

        (SELECT STRING_AGG(COLORCODE, ',') FROM OVDLINECOLORS) AS COL

    FROM TRAINUPDATEDDATA T
    LEFT JOIN TRAINSTATUS TS
        ON TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH
       AND TS.STATUS_CODE    = T.TRAIN_STATUS_CODE
    CROSS APPLY (
        SELECT
            CASE
                WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
                 AND NULLIF(LTRIM(RTRIM(CONVERT(NVARCHAR(50), T.MERGED_TRAIN))), '') IS NOT NULL
                THEN 1 ELSE 0
            END AS IsMerge,
            CASE WHEN TRY_CONVERT(INT, T.MERGED_POS) = 1 THEN 1 ELSE 0 END AS MergedFirst,

            CONVERT(NVARCHAR(50),  T.TRAIN_NUMBER)                            AS OwnNo,
            CONVERT(NVARCHAR(500), ISNULL(T.TRAIN_NAME_ENGLISH, ''))          AS OwnNameE,
            CONVERT(NVARCHAR(500), ISNULL(T.TRAIN_NAME_HINDI,   ''))          AS OwnNameH,
            CONVERT(NVARCHAR(500), ISNULL(T.TRAIN_NAME_REGIONAL,''))          AS OwnNameR,

            LTRIM(RTRIM(CONVERT(NVARCHAR(50), ISNULL(T.MERGED_TRAIN, ''))))   AS MrgNo,
            CONVERT(NVARCHAR(500), ISNULL(T.MergedTrainEnglish,  ''))         AS MrgNameE,
            CONVERT(NVARCHAR(500), ISNULL(T.MergedTrainHindi,    ''))         AS MrgNameH,
            CONVERT(NVARCHAR(500), ISNULL(T.MergedTrainRegional, ''))         AS MrgNameR
    ) M
    WHERE T.TADB_SEND_DATA = 1
      AND @IsActive = 1
    ORDER BY T.TRAIN_SORT_TIME;

    -- ---------------------------------------------------------------
    -- Settings row (running station from ADMINSETTING)
    -- ---------------------------------------------------------------
    SELECT
        BS.Intensity                              AS [INT],
        BS.DelayTime                              AS PTO,
        BS.DTO                                    AS DTO,
        BS.SHOW_COACHES                           AS ISCCD,
        BS.SHOW_TIME                              AS ISSHOWTIME,
        BS.SHOW_MANUAL_MESSAGES                   AS ISSHOWMESSAGE,
        FS.SIZE                                   AS CHR,
        BS.DISPLAY_EFFECT                         AS EFF,
        BS.SCROLLING_SPEED                        AS SPD,
        FORMAT(GETDATE(),'HH:mm:ss')              AS TOD,
        CASE WHEN ISNULL(BS.RST_Soft_Reset, 0) = 1 THEN 'Y' ELSE 'N' END AS RST,
        @LangCode                                 AS LANG,

        -- Running station from ADMINSETTING
        ISNULL(A.RUNNING_STATION_NAME, '') AS STN,
        ISNULL(A.STATION_CODE,         '') AS STC
    FROM BOARDSETTING BS
    LEFT JOIN FontSize FS
        ON FS.SIZE_ID = BS.FONT_SIZE
    OUTER APPLY (
        SELECT TOP (1)
               RUNNING_STATION_NAME,
               STATION_CODE
        FROM ADMINSETTING
        ORDER BY Sr_No
    ) A
    WHERE BS.BOARD_NAME = 'TVD'
      AND ISNULL(BS.IsActive, 0) = 1;
END