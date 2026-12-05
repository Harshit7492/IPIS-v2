
CREATE PROCEDURE [dbo].[USP_GET_LIVE_DATA]
(
    @PlatformNo NVARCHAR(10) = NULL,
    @DeviceType NVARCHAR(20) = NULL,
    @DeviceIP NVARCHAR(50) = NULL,
    @DisplayType NVARCHAR(100) = NULL
)
AS
BEGIN

SET NOCOUNT ON;

DECLARE @LastIPPart VARCHAR(10)
DECLARE @Language NVARCHAR(40)
DECLARE @HubPF NVARCHAR(10)
SET @LastIPPart = RIGHT(@DeviceIP, CHARINDEX('.', REVERSE(@DeviceIP)) - 1)
SELECT @HubPF = CAST(PF_ID AS NVARCHAR(10)) FROM HUBCONFIG WITH (NOLOCK) WHERE PF_ID = TRY_CONVERT(INT, @PlatformNo); 
IF @Language IS NULL SET @Language = 'English'

IF UPPER(@DeviceType) = 'PDC' AND EXISTS ( SELECT 1 FROM HUBCONFIG WITH (NOLOCK) WHERE PF_ID = TRY_CONVERT(INT, @PlatformNo) )
   BEGIN
IF EXISTS ( SELECT 1  FROM STRING_SPLIT(@DisplayType, ',')  WHERE UPPER(LTRIM(RTRIM(value))) IN ('SLDB', 'MLDB', 'OVDB', 'AGDV', 'CGDB','PFD','AGDB') HAVING  COUNT(CASE WHEN UPPER(LTRIM(RTRIM(value))) = 'CGDB' THEN 1 END) > 0 AND COUNT(CASE WHEN UPPER(LTRIM(RTRIM(value))) IN ('SLDB', 'MLDB', 'OVDB', 'AGDV','AGDB') THEN 1 END) > 0)
BEGIN
        SELECT 
            --TRAIN_NUMBER AS TNO,
			CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MERGED_TRAIN)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NUMBER, '#', T.MERGED_TRAIN)
    ELSE CAST(T.TRAIN_NUMBER AS NVARCHAR(50))
END AS TNO,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainEnglish)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NAME_ENGLISH, '#', T.MergedTrainEnglish)
    ELSE ISNULL(T.TRAIN_NAME_ENGLISH, '')
END AS TNE,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainHindi)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_HINDI, ''), '#', T.MergedTrainHindi)
    ELSE ISNULL(T.TRAIN_NAME_HINDI, '')
END AS TNH,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainRegional)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_REGIONAL, ''), '#', T.MergedTrainRegional)
    ELSE ISNULL(T.TRAIN_NAME_REGIONAL, '')
END AS TNR,
ISNULL(TRAIN_STATUS_CODE,'') AS ADF,
            FORMAT(ACTUAL_ARRIVAL_TIME, 'HH:mm') AS SAT,
            FORMAT(ACTUAL_DEPARTURE_TIME, 'HH:mm') AS SDT,
CASE
    WHEN TRY_CONVERT(INT, ACTUAL_PLATFORM_NUMBER) IS NOT NULL
        THEN RIGHT('00' + CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10)), 2)
    ELSE CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10))
END AS PNO,			CONCAT(
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(TS.STATUS_ENGLISH, '#', TS.STATUS_HINDI_DISPLAY, '#', TS.STATUS_REGIONAL_DISPLAY)
                             FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            '##'
                        ) + '|-'
                    ELSE
                        ISNULL(
                            (SELECT TOP (1) TS.STA_StatusCode FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            ''
                        )
                END,
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(STATION_NAME_ENGLISH, '#', STATION_NAME_HINDI, '#', STATION_NAME_REGIONAL)
                             FROM STATION S WHERE S.STATION_CODE = T.DIV_HELD_TERM_STATION_CODE),
                            ''
                        )
                    ELSE ''
                END
            ) AS STA,

			CONCAT(
				(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 5), ',', -- TNo
				(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 6), ',', -- TName
				(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 8), ',', -- A/D
				(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SAT
				(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SDT
				(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 9),       -- PF
				(SELECT StatusColour from TRAINSTATUS where STATUS_CODE = T.TRAIN_STATUS_ENGLISH)
			) AS COL,
CGDB_SEND_DATA,
			TADB_SEND_DATA
        FROM TRAINUPDATEDDATA T
        WHERE (@HubPF IS NULL OR ACTUAL_PLATFORM_NUMBER = @PlatformNo) 
              AND ( TADB_SEND_DATA = 1 OR CGDB_SEND_DATA = 1 )
        ORDER BY TRAIN_SORT_TIME;

        -- FIX: identify the CGDB board (no BOARD_IP) instead of every board on the platform
        SELECT 
            Intensity AS [INT], DelayTime AS PTO, DTO AS DTO, FS.SIZE_VALUE AS CHR,
            DE.EFFECT_VALUE AS EFF, SCROLLING_SPEED AS SPD,
			
 CONCAT(
    -- English
    CASE 
        WHEN BS.LANGUAGES LIKE '%English%' 
        THEN ISNULL(GM.MESSAGE_ENGLISH, '')
        ELSE ''
    END,

    -- Separator after English when another configured language follows
    CASE
        WHEN BS.LANGUAGES LIKE '%English%'
             AND (
                 BS.LANGUAGES LIKE '%Hindi%'
                 OR EXISTS (
                     SELECT 1
                     FROM STRING_SPLIT(BS.LANGUAGES, '+')
                     WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
                       AND LTRIM(RTRIM(value)) <> ''
                 )
             )
        THEN '#'
        ELSE ''
    END,

    -- Hindi
    CASE 
        WHEN BS.LANGUAGES LIKE '%Hindi%' 
        THEN ISNULL(GM.MESSAGE_HINDI, '')
        ELSE ''
    END,

    -- Separator before Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN '#'
        ELSE ''
    END,

    -- Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN ISNULL(GM.MESSAGE_REGIONAL, '')
        ELSE ''
    END
) AS MSG,
            FORMAT(GETDATE(),'HH:mm:ss') AS TOD,
            CASE WHEN ISNULL(RST_Soft_Reset, 0) = 1 THEN 'Y' ELSE 'N' END AS RST,
            STUFF(
                CONCAT(
                    CASE WHEN @Language LIKE '%English%' THEN '#E' ELSE '' END,
                    CASE WHEN @Language LIKE '%Hindi%' THEN '#H' ELSE '' END,
                    CASE WHEN EXISTS (
                            SELECT 1 FROM STRING_SPLIT(@Language, '+')
                            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi') AND LTRIM(RTRIM(value)) <> ''
                        ) THEN '#R' ELSE '' END
                ), 1, 1, ''
            ) AS LANG
        FROM BOARDSETTING BS
        LEFT JOIN FontSize FS ON FS.SIZE_ID = BS.FONT_SIZE
		LEFT JOIN DisplayEffect DE  ON DE.EFFECT_ID = BS.DISPLAY_EFFECT
		LEFT JOIN GENERALMESSAGE GM  ON GM.DISPLAY_STATUS = 1
        WHERE BS.BOARD_NAME='Coach Guidance Display Board' AND BS.PF_NO = @PlatformNo;

        RETURN;
    END
    ELSE IF EXISTS (SELECT 1 FROM STRING_SPLIT(@DisplayType, ',') WHERE UPPER(LTRIM(RTRIM(value))) = 'CGDB')
    BEGIN
	 SELECT TOP (1)
        @Language = NULLIF(LTRIM(RTRIM(BS.LANGUAGES)), '')
    FROM BOARDSETTING BS WITH (NOLOCK)
    WHERE BS.BOARD_NAME = 'Coach Guidance Display Board'
      AND BS.PF_NO = @PlatformNo
        SELECT 
     CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MERGED_TRAIN)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NUMBER, '#', T.MERGED_TRAIN)
    ELSE CAST(T.TRAIN_NUMBER AS NVARCHAR(50))
END AS TNO,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainEnglish)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NAME_ENGLISH, '#', T.MergedTrainEnglish)
    ELSE ISNULL(T.TRAIN_NAME_ENGLISH, '')
END AS TNE,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainHindi)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_HINDI, ''), '#', T.MergedTrainHindi)
    ELSE ISNULL(T.TRAIN_NAME_HINDI, '')
END AS TNH,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainRegional)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_REGIONAL, ''), '#', T.MergedTrainRegional)
    ELSE ISNULL(T.TRAIN_NAME_REGIONAL, '')
END AS TNR,
            ISNULL(TRAIN_STATUS_CODE,'') AS ADF,
            FORMAT(ACTUAL_ARRIVAL_TIME, 'HH:mm') AS SAT,
            FORMAT(ACTUAL_DEPARTURE_TIME, 'HH:mm') AS SDT,
CASE
    WHEN TRY_CONVERT(INT, ACTUAL_PLATFORM_NUMBER) IS NOT NULL
        THEN RIGHT('00' + CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10)), 2)
    ELSE CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10))
END AS PNO,            CONCAT(
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(TS.STATUS_ENGLISH, '#', TS.STATUS_HINDI_DISPLAY, '#', TS.STATUS_REGIONAL_DISPLAY)
                             FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            '##'
                        ) + '|-'
                    ELSE
                        ISNULL(
                            (SELECT TOP (1) TS.STA_StatusCode FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            ''
                        )
                END,
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(STATION_NAME_ENGLISH, '#', STATION_NAME_HINDI, '#', STATION_NAME_REGIONAL)
                             FROM STATION S WHERE S.STATION_CODE = T.DIV_HELD_TERM_STATION_CODE),
                            ''
                        )
                    ELSE ''
                END
            ) AS STA,
					   CASE
				-- English + Hindi (+ any regional, regional is ignored for coaches)
				WHEN @Language LIKE '%English%' AND @Language LIKE '%Hindi%' THEN (
					SELECT STRING_AGG(S.value + '#' + ISNULL(L.LEGEND_HINDI, S.value), ',')
						   WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
					LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)

				-- Hindi (+ regional) without English
				WHEN @Language LIKE '%Hindi%' THEN (
					SELECT STRING_AGG(ISNULL(L.LEGEND_HINDI, S.value), '')
						   WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
					LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)

				-- English only, or English + regional
				WHEN @Language LIKE '%English%' THEN (
					SELECT STRING_AGG(S.value, ',') WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S)

				ELSE REPLACE(T.COACH_SEQUENCE, '-', '#') + '#'
			END AS CCD,
			CONCAT(
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 5), ',', -- TNo
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 6), ',', -- TName
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 8), ',', -- A/D
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SAT
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SDT
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 9),       -- PF
							(SELECT StatusColour from TRAINSTATUS where STATUS_CODE = T.TRAIN_STATUS_ENGLISH)
						) AS COL,
			TADB_SEND_DATA,
			CGDB_SEND_DATA
        FROM TRAINUPDATEDDATA T
        WHERE (@HubPF IS NULL OR ACTUAL_PLATFORM_NUMBER = @PlatformNo) 
              AND CGDB_SEND_DATA = 1
        ORDER BY TRAIN_SORT_TIME;

        SELECT 
            Intensity AS [INT], DelayTime AS PTO, DTO AS DTO, FS.SIZE_VALUE AS CHR,
             DE.EFFECT_VALUE AS EFF, SCROLLING_SPEED AS SPD,
			 
 CONCAT(
    -- English
    CASE 
        WHEN BS.LANGUAGES LIKE '%English%' 
        THEN ISNULL(GM.MESSAGE_ENGLISH, '')
        ELSE ''
    END,

    -- Separator after English when another configured language follows
    CASE
        WHEN BS.LANGUAGES LIKE '%English%'
             AND (
                 BS.LANGUAGES LIKE '%Hindi%'
                 OR EXISTS (
                     SELECT 1
                     FROM STRING_SPLIT(BS.LANGUAGES, '+')
                     WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
                       AND LTRIM(RTRIM(value)) <> ''
                 )
             )
        THEN '#'
        ELSE ''
    END,

    -- Hindi
    CASE 
        WHEN BS.LANGUAGES LIKE '%Hindi%' 
        THEN ISNULL(GM.MESSAGE_HINDI, '')
        ELSE ''
    END,

    -- Separator before Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN '#'
        ELSE ''
    END,

    -- Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN ISNULL(GM.MESSAGE_REGIONAL, '')
        ELSE ''
    END
) AS MSG,
            FORMAT(GETDATE(),'HH:mm:ss') AS TOD,
            CASE WHEN ISNULL(RST_Soft_Reset, 0) = 1 THEN 'Y' ELSE 'N' END AS RST,
               STUFF(
                CONCAT(
                    CASE WHEN LANGUAGES LIKE '%English%' THEN '#E' ELSE '' END,
                    CASE WHEN LANGUAGES LIKE '%Hindi%' THEN '#H' ELSE '' END,
                    CASE WHEN EXISTS (
                            SELECT 1 FROM STRING_SPLIT(LANGUAGES, '+')
                            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi') AND LTRIM(RTRIM(value)) <> ''
                        ) THEN '#R' ELSE '' END
                ), 1, 1, ''
            ) AS LANG
        FROM BOARDSETTING BS
        LEFT JOIN FontSize FS ON FS.SIZE_ID = BS.FONT_SIZE
		LEFT JOIN DisplayEffect DE  ON DE.EFFECT_ID = BS.DISPLAY_EFFECT
		LEFT JOIN GENERALMESSAGE GM  ON GM.DISPLAY_STATUS = 1
        WHERE BS.BOARD_NAME='Coach Guidance Display Board' AND BS.PF_NO = @PlatformNo;

        RETURN;
    END
    ELSE
    BEGIN 
        SELECT 
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MERGED_TRAIN)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NUMBER, '#', T.MERGED_TRAIN)
    ELSE CAST(T.TRAIN_NUMBER AS NVARCHAR(50))
END AS TNO,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainEnglish)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NAME_ENGLISH, '#', T.MergedTrainEnglish)
    ELSE ISNULL(T.TRAIN_NAME_ENGLISH, '')
END AS TNE,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainHindi)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_HINDI, ''), '#', T.MergedTrainHindi)
    ELSE ISNULL(T.TRAIN_NAME_HINDI, '')
END AS TNH,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainRegional)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_REGIONAL, ''), '#', T.MergedTrainRegional)
    ELSE ISNULL(T.TRAIN_NAME_REGIONAL, '')
END AS TNR,
            ISNULL(TRAIN_STATUS_CODE,'') AS ADF,
            FORMAT(ACTUAL_ARRIVAL_TIME, 'HH:mm') AS SAT,
            FORMAT(ACTUAL_DEPARTURE_TIME, 'HH:mm') AS SDT,
CASE
    WHEN TRY_CONVERT(INT, ACTUAL_PLATFORM_NUMBER) IS NOT NULL
        THEN RIGHT('00' + CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10)), 2)
    ELSE CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10))
END AS PNO,			CONCAT(
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(TS.STATUS_ENGLISH, '#', TS.STATUS_HINDI_DISPLAY, '#', TS.STATUS_REGIONAL_DISPLAY)
                             FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            '##'
                        ) + '|-'
                    ELSE
                        ISNULL(
                            (SELECT TOP (1) TS.STA_StatusCode FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            ''
                        )
                END,
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(STATION_NAME_ENGLISH, '#', STATION_NAME_HINDI, '#', STATION_NAME_REGIONAL)
                             FROM STATION S WHERE S.STATION_CODE = T.DIV_HELD_TERM_STATION_CODE),
                            ''
                        )
                    ELSE ''
                END
            ) AS STA,
					 CASE
				-- English + Hindi (+ any regional, regional is ignored for coaches)
				WHEN @Language LIKE '%English%' AND @Language LIKE '%Hindi%' THEN (
					SELECT STRING_AGG(S.value + '#' + ISNULL(L.LEGEND_HINDI, S.value), ',')
						   WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
					LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)

				-- Hindi (+ regional) without English
				WHEN @Language LIKE '%Hindi%' THEN (
					SELECT STRING_AGG(ISNULL(L.LEGEND_HINDI, S.value), '')
						   WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
					LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)

				-- English only, or English + regional
				WHEN @Language LIKE '%English%' THEN (
					SELECT STRING_AGG(S.value, ',') WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S)

				ELSE REPLACE(T.COACH_SEQUENCE, '-', '#') + '#'
			END AS CCD,
			CONCAT(
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 5), ',', -- TNo
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 6), ',', -- TName
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 8), ',', -- A/D
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SAT
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SDT
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 9),       -- PF
							(SELECT StatusColour from TRAINSTATUS where STATUS_CODE = T.TRAIN_STATUS_ENGLISH)
						) AS COL,
			TADB_SEND_DATA,
			CGDB_SEND_DATA
        FROM TRAINUPDATEDDATA T
        WHERE (@PlatformNo IS NULL OR ACTUAL_PLATFORM_NUMBER = @PlatformNo) 
              AND TADB_SEND_DATA = 1
        ORDER BY TRAIN_SORT_TIME;

        -- FIX: this board has its own unique IP — use it instead of PF_NO alone
        SELECT Top 1
            Intensity AS [INT], DelayTime AS PTO, DTO AS DTO, FS.SIZE_VALUE AS CHR,
            DE.EFFECT_VALUE AS EFF, SCROLLING_SPEED AS SPD,
			
 CONCAT(
    -- English
    CASE 
        WHEN BS.LANGUAGES LIKE '%English%' 
        THEN ISNULL(GM.MESSAGE_ENGLISH, '')
        ELSE ''
    END,

    -- Separator after English when another configured language follows
    CASE
        WHEN BS.LANGUAGES LIKE '%English%'
             AND (
                 BS.LANGUAGES LIKE '%Hindi%'
                 OR EXISTS (
                     SELECT 1
                     FROM STRING_SPLIT(BS.LANGUAGES, '+')
                     WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
                       AND LTRIM(RTRIM(value)) <> ''
                 )
             )
        THEN '#'
        ELSE ''
    END,

    -- Hindi
    CASE 
        WHEN BS.LANGUAGES LIKE '%Hindi%' 
        THEN ISNULL(GM.MESSAGE_HINDI, '')
        ELSE ''
    END,

    -- Separator before Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN '#'
        ELSE ''
    END,

    -- Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN ISNULL(GM.MESSAGE_REGIONAL, '')
        ELSE ''
    END
) AS MSG,
            FORMAT(GETDATE(),'HH:mm:ss') AS TOD,
            CASE WHEN ISNULL(RST_Soft_Reset, 0) = 1 THEN 'Y' ELSE 'N' END AS RST,
            STUFF(
                CONCAT(
                    CASE WHEN LANGUAGES LIKE '%English%' THEN '#E' ELSE '' END,
                    CASE WHEN LANGUAGES LIKE '%Hindi%' THEN '#H' ELSE '' END,
                    CASE WHEN EXISTS (
                            SELECT 1 FROM STRING_SPLIT(LANGUAGES, '+')
                            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi') AND LTRIM(RTRIM(value)) <> ''
                        ) THEN '#R' ELSE '' END
                ), 1, 1, ''
            ) AS LANG
        FROM BOARDSETTING BS
        LEFT JOIN FontSize FS ON FS.SIZE_ID = BS.FONT_SIZE
	   LEFT JOIN DisplayEffect DE  ON DE.EFFECT_ID = BS.DISPLAY_EFFECT
	   LEFT JOIN GENERALMESSAGE GM  ON GM.DISPLAY_STATUS = 1
        WHERE  BS.PF_NO = @PlatformNo;

        RETURN;
    END
  END


ELSE IF UPPER(@PlatformNo) IN ('0', 'ALL') AND EXISTS ( SELECT 1 FROM BOARDSETTING WHERE BOARD_IP = @DeviceIP )
 BEGIN 
    IF UPPER(@DeviceType) = 'CGDB'
    BEGIN
        SELECT 
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MERGED_TRAIN)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NUMBER, '#', T.MERGED_TRAIN)
    ELSE CAST(T.TRAIN_NUMBER AS NVARCHAR(50))
END AS TNO,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainEnglish)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NAME_ENGLISH, '#', T.MergedTrainEnglish)
    ELSE ISNULL(T.TRAIN_NAME_ENGLISH, '')
END AS TNE,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainHindi)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_HINDI, ''), '#', T.MergedTrainHindi)
    ELSE ISNULL(T.TRAIN_NAME_HINDI, '')
END AS TNH,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainRegional)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_REGIONAL, ''), '#', T.MergedTrainRegional)
    ELSE ISNULL(T.TRAIN_NAME_REGIONAL, '')
END AS TNR,
            ISNULL(TRAIN_STATUS_CODE,'') AS ADF,
            FORMAT(ACTUAL_ARRIVAL_TIME, 'HH:mm') AS SAT,
            FORMAT(ACTUAL_DEPARTURE_TIME, 'HH:mm') AS SDT,
CASE
    WHEN TRY_CONVERT(INT, ACTUAL_PLATFORM_NUMBER) IS NOT NULL
        THEN RIGHT('00' + CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10)), 2)
    ELSE CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10))
END AS PNO,			CONCAT(
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(TS.STATUS_ENGLISH, '#', TS.STATUS_HINDI_DISPLAY, '#', TS.STATUS_REGIONAL_DISPLAY)
                             FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            '##'
                        ) + '|-'
                    ELSE
                        ISNULL(
                            (SELECT TOP (1) TS.STA_StatusCode FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            ''
                        )
                END,
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(STATION_NAME_ENGLISH, '#', STATION_NAME_HINDI, '#', STATION_NAME_REGIONAL)
                             FROM STATION S WHERE S.STATION_CODE = T.DIV_HELD_TERM_STATION_CODE),
                            ''
                        )
                    ELSE ''
                END
            ) AS STA,
						CASE
				-- English + Hindi (+ any regional, regional is ignored for coaches)
				WHEN @Language LIKE '%English%' AND @Language LIKE '%Hindi%' THEN (
					SELECT STRING_AGG(S.value + '#' + ISNULL(L.LEGEND_HINDI, S.value), ',')
						   WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
					LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)

				-- Hindi (+ regional) without English
				WHEN @Language LIKE '%Hindi%' THEN (
					SELECT STRING_AGG(ISNULL(L.LEGEND_HINDI, S.value), '')
						   WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
					LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)

				-- English only, or English + regional
				WHEN @Language LIKE '%English%' THEN (
					SELECT STRING_AGG(S.value, ',') WITHIN GROUP (ORDER BY S.ordinal)
					FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
						  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S)

				ELSE REPLACE(T.COACH_SEQUENCE, '-', '#') + '#'
			END AS CCD,
		CONCAT(
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 5), ',', -- TNo
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 6), ',', -- TName
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 8), ',', -- A/D
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SAT
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SDT
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 9),       -- PF
						(SELECT StatusColour from TRAINSTATUS where STATUS_CODE = T.TRAIN_STATUS_ENGLISH)
					) AS COL,
			TADB_SEND_DATA,
			CGDB_SEND_DATA
        FROM TRAINUPDATEDDATA T
        WHERE CGDB_SEND_DATA = 1
        ORDER BY TRAIN_SORT_TIME;
    END
    ELSE
    BEGIN
        SELECT 
            TRAIN_NUMBER AS TNO,
            TRAIN_NAME_ENGLISH AS TNE,
            ISNULL(TRAIN_NAME_HINDI, '') AS TNH,
            ISNULL(TRAIN_NAME_REGIONAL, '') AS TNR,
            ISNULL(TRAIN_STATUS_CODE,'') AS ADF,
            FORMAT(ACTUAL_ARRIVAL_TIME, 'HH:mm') AS SAT,
            FORMAT(ACTUAL_DEPARTURE_TIME, 'HH:mm') AS SDT,
CASE
    WHEN TRY_CONVERT(INT, ACTUAL_PLATFORM_NUMBER) IS NOT NULL
        THEN RIGHT('00' + CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10)), 2)
    ELSE CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10))
END AS PNO,			CONCAT(
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(TS.STATUS_ENGLISH, '#', TS.STATUS_HINDI_DISPLAY, '#', TS.STATUS_REGIONAL_DISPLAY)
                             FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            '##'
                        ) + '|-'
                    ELSE
                        ISNULL(
                            (SELECT TOP (1) TS.STA_StatusCode FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            ''
                        )
                END,
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(STATION_NAME_ENGLISH, '#', STATION_NAME_HINDI, '#', STATION_NAME_REGIONAL)
                             FROM STATION S WHERE S.STATION_CODE = T.DIV_HELD_TERM_STATION_CODE),
                            ''
                        )
                    ELSE ''
                END
            ) AS STA,
						 CASE
					-- English + Hindi (+ any regional, regional is ignored for coaches)
					WHEN @Language LIKE '%English%' AND @Language LIKE '%Hindi%' THEN (
						SELECT STRING_AGG(S.value + '#' + ISNULL(L.LEGEND_HINDI, S.value), ',')
							   WITHIN GROUP (ORDER BY S.ordinal)
						FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
							  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
						LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)

					-- Hindi (+ regional) without English
					WHEN @Language LIKE '%Hindi%' THEN (
						SELECT STRING_AGG(ISNULL(L.LEGEND_HINDI, S.value), '')
							   WITHIN GROUP (ORDER BY S.ordinal)
						FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
							  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
						LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)

					-- English only, or English + regional
					WHEN @Language LIKE '%English%' THEN (
						SELECT STRING_AGG(S.value, ',') WITHIN GROUP (ORDER BY S.ordinal)
						FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal
							  FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S)

					ELSE REPLACE(T.COACH_SEQUENCE, '-', '#') + '#'
				END AS CCD,
			CONCAT(
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 5), ',', -- TNo
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 6), ',', -- TName
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 8), ',', -- A/D
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SAT
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SDT
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 9),       -- PF
							(SELECT StatusColour from TRAINSTATUS where STATUS_CODE = T.TRAIN_STATUS_ENGLISH)
						) AS COL,
			TADB_SEND_DATA,
			CGDB_SEND_DATA
        FROM TRAINUPDATEDDATA T
        WHERE TADB_SEND_DATA = 1
        ORDER BY TRAIN_SORT_TIME;
    END

   SELECT
            Intensity AS [INT], DelayTime AS PTO, DTO AS DTO, FS.SIZE_VALUE AS CHR,
             DE.EFFECT_VALUE AS EFF, SCROLLING_SPEED AS SPD,

 CONCAT(
    -- English
    CASE 
        WHEN BS.LANGUAGES LIKE '%English%' 
        THEN ISNULL(GM.MESSAGE_ENGLISH, '')
        ELSE ''
    END,

    -- Separator after English when another configured language follows
    CASE
        WHEN BS.LANGUAGES LIKE '%English%'
             AND (
                 BS.LANGUAGES LIKE '%Hindi%'
                 OR EXISTS (
                     SELECT 1
                     FROM STRING_SPLIT(BS.LANGUAGES, '+')
                     WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
                       AND LTRIM(RTRIM(value)) <> ''
                 )
             )
        THEN '#'
        ELSE ''
    END,

    -- Hindi
    CASE 
        WHEN BS.LANGUAGES LIKE '%Hindi%' 
        THEN ISNULL(GM.MESSAGE_HINDI, '')
        ELSE ''
    END,

    -- Separator before Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN '#'
        ELSE ''
    END,

    -- Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN ISNULL(GM.MESSAGE_REGIONAL, '')
        ELSE ''
    END
) AS MSG,
			 GM.MESSAGE_CODE AS MST,
            FORMAT(GETDATE(),'HH:mm:ss') AS TOD,
            CASE WHEN ISNULL(RST_Soft_Reset, 0) = 1 THEN 'Y' ELSE 'N' END AS RST,
             STUFF(
                CONCAT(
                    CASE WHEN LANGUAGES LIKE '%English%' THEN '#E' ELSE '' END,
                    CASE WHEN LANGUAGES LIKE '%Hindi%' THEN '#H' ELSE '' END,
                    CASE WHEN EXISTS (
                            SELECT 1 FROM STRING_SPLIT(LANGUAGES, '+')
                            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi') AND LTRIM(RTRIM(value)) <> ''
                        ) THEN '#R' ELSE '' END
                ), 1, 1, ''
            ) AS LANG
        FROM BOARDSETTING BS
        LEFT JOIN FontSize FS ON FS.SIZE_ID = BS.FONT_SIZE
		LEFT JOIN DisplayEffect DE  ON DE.EFFECT_ID = BS.DISPLAY_EFFECT
		LEFT JOIN GENERALMESSAGE GM  ON GM.DISPLAY_STATUS = 1
        WHERE  BS.BOARD_IP = @DeviceIP;

  END

ELSE IF UPPER(@PlatformNo) NOT IN ('0', 'ALL')   AND EXISTS ( SELECT 1 FROM BOARDSETTING WHERE BOARD_IP = @DeviceIP )
 BEGIN 
	IF UPPER(@DeviceType) = 'CGDB'
	BEGIN
		SELECT 
        CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MERGED_TRAIN)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NUMBER, '#', T.MERGED_TRAIN)
    ELSE CAST(T.TRAIN_NUMBER AS NVARCHAR(50))
END AS TNO,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainEnglish)), '') IS NOT NULL
    THEN CONCAT(T.TRAIN_NAME_ENGLISH, '#', T.MergedTrainEnglish)
    ELSE ISNULL(T.TRAIN_NAME_ENGLISH, '')
END AS TNE,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGED'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainHindi)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_HINDI, ''), '#', T.MergedTrainHindi)
    ELSE ISNULL(T.TRAIN_NAME_HINDI, '')
END AS TNH,
CASE
    WHEN T.TRAIN_STATUS_ENGLISH = 'MERGE'
         AND NULLIF(LTRIM(RTRIM(T.MergedTrainRegional)), '') IS NOT NULL
    THEN CONCAT(ISNULL(T.TRAIN_NAME_REGIONAL, ''), '#', T.MergedTrainRegional)
    ELSE ISNULL(T.TRAIN_NAME_REGIONAL, '')
END AS TNR,
            ISNULL(TRAIN_STATUS_CODE,'') AS ADF,
            FORMAT(ACTUAL_ARRIVAL_TIME, 'HH:mm') AS SAT,
            FORMAT(ACTUAL_DEPARTURE_TIME, 'HH:mm') AS SDT,
CASE
    WHEN TRY_CONVERT(INT, ACTUAL_PLATFORM_NUMBER) IS NOT NULL
        THEN RIGHT('00' + CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10)), 2)
    ELSE CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10))
END AS PNO,            CONCAT(
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(TS.STATUS_ENGLISH, '#', TS.STATUS_HINDI_DISPLAY, '#', TS.STATUS_REGIONAL_DISPLAY)
                             FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            '##'
                        ) + '|-'
                    ELSE
                        ISNULL(
                            (SELECT TOP (1) TS.STA_StatusCode FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            ''
                        )
                END,
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(STATION_NAME_ENGLISH, '#', STATION_NAME_HINDI, '#', STATION_NAME_REGIONAL)
                             FROM STATION S WHERE S.STATION_CODE = T.DIV_HELD_TERM_STATION_CODE),
                            ''
                        )
                    ELSE ''
                END
            ) AS STA,
            CASE
                WHEN @Language = 'English' THEN (
                    SELECT STRING_AGG(S.value, ',') WITHIN GROUP (ORDER BY S.ordinal) 
                    FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S)
                WHEN @Language = 'Hindi' THEN
                    (SELECT STRING_AGG(ISNULL(L.LEGEND_HINDI, S.value), '') WITHIN GROUP (ORDER BY S.ordinal)
                     FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
                     LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)
                WHEN @Language IN ('Hindi+English', 'English+Hindi') THEN
                    (SELECT STRING_AGG(S.value + '#' + ISNULL(L.LEGEND_HINDI, S.value), ',') WITHIN GROUP (ORDER BY S.ordinal)
                     FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
                     LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)
                ELSE
                    REPLACE(T.COACH_SEQUENCE, '-', '#') + '#'
            END AS CCD,
		CONCAT(
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 5), ',', -- TNo
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 6), ',', -- TName
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 8), ',', -- A/D
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SAT
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SDT
						(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 9),       -- PF
						(SELECT StatusColour from TRAINSTATUS where STATUS_CODE = T.TRAIN_STATUS_ENGLISH)
					) AS COL,
			TADB_SEND_DATA,
			CGDB_SEND_DATA
        FROM TRAINUPDATEDDATA T
        WHERE (@PlatformNo IS NULL OR ACTUAL_PLATFORM_NUMBER = @PlatformNo) 
              AND CGDB_SEND_DATA = 1
        ORDER BY TRAIN_SORT_TIME;
	END
	ELSE
	BEGIN
		SELECT 
            TRAIN_NUMBER AS TNO,
            TRAIN_NAME_ENGLISH AS TNE,
            ISNULL(TRAIN_NAME_HINDI, '') AS TNH,
            ISNULL(TRAIN_NAME_REGIONAL, '') AS TNR,
            ISNULL(TRAIN_STATUS_CODE,'') AS ADF,
            FORMAT(ACTUAL_ARRIVAL_TIME, 'HH:mm') AS SAT,
            FORMAT(ACTUAL_DEPARTURE_TIME, 'HH:mm') AS SDT,
CASE
    WHEN TRY_CONVERT(INT, ACTUAL_PLATFORM_NUMBER) IS NOT NULL
        THEN RIGHT('00' + CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10)), 2)
    ELSE CAST(ACTUAL_PLATFORM_NUMBER AS VARCHAR(10))
END AS PNO,            CONCAT(
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(TS.STATUS_ENGLISH, '#', TS.STATUS_HINDI_DISPLAY, '#', TS.STATUS_REGIONAL_DISPLAY)
                             FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            '##'
                        ) + '|-'
                    ELSE
                        ISNULL(
                            (SELECT TOP (1) TS.STA_StatusCode FROM TRAINSTATUS TS WHERE TS.STATUS_ENGLISH = T.TRAIN_STATUS_ENGLISH),
                            ''
                        )
                END,
                CASE 
                    WHEN T.TRAIN_STATUS_ENGLISH IN ('TERMINATED', 'DIVERTED', 'CANCELLED', 'MERGE','HAS ARRIVED ON','INDEFINITE LATE','RESCHEDULED','CHANGE OF SOURCE') THEN
                        ISNULL(
                            (SELECT TOP (1) CONCAT(STATION_NAME_ENGLISH, '#', STATION_NAME_HINDI, '#', STATION_NAME_REGIONAL)
                             FROM STATION S WHERE S.STATION_CODE = T.DIV_HELD_TERM_STATION_CODE),
                            ''
                        )
                    ELSE ''
                END
            ) AS STA,
            CASE
                WHEN @Language = 'English' THEN (
                    SELECT STRING_AGG(S.value, ',') WITHIN GROUP (ORDER BY S.ordinal) 
                    FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S)
                WHEN @Language = 'Hindi' THEN
                    (SELECT STRING_AGG(ISNULL(L.LEGEND_HINDI, S.value), '') WITHIN GROUP (ORDER BY S.ordinal)
                     FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
                     LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)
                WHEN @Language IN ('Hindi+English', 'English+Hindi') THEN
                    (SELECT STRING_AGG(S.value + '#' + ISNULL(L.LEGEND_HINDI, S.value), ',') WITHIN GROUP (ORDER BY S.ordinal)
                     FROM (SELECT value, ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS ordinal FROM STRING_SPLIT(T.COACH_SEQUENCE, '-')) S
                     LEFT JOIN LEGENDLIST L ON L.LEGEND = S.value)
                ELSE
                    REPLACE(T.COACH_SEQUENCE, '-', '#') + '#'
            END AS CCD,
			CONCAT(
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 5), ',', -- TNo
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 6), ',', -- TName
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 8), ',', -- A/D
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SAT
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 7), ',', -- SDT
							(SELECT COLORCODE FROM OVDLINECOLORS WHERE ID = 9),       -- PF
							(SELECT StatusColour from TRAINSTATUS where STATUS_CODE = T.TRAIN_STATUS_ENGLISH)
						) AS COL,
			TADB_SEND_DATA,
			CGDB_SEND_DATA
        FROM TRAINUPDATEDDATA T
        WHERE (@PlatformNo IS NULL OR ACTUAL_PLATFORM_NUMBER = @PlatformNo) 
              AND TADB_SEND_DATA = 1
        ORDER BY TRAIN_SORT_TIME;
	END

       SELECT 
            Intensity AS [INT], DelayTime AS PTO, DTO AS DTO, FS.SIZE_VALUE AS CHR,
             DE.EFFECT_VALUE AS EFF, SCROLLING_SPEED AS SPD,
		
 CONCAT(
    -- English
    CASE 
        WHEN BS.LANGUAGES LIKE '%English%' 
        THEN ISNULL(GM.MESSAGE_ENGLISH, '')
        ELSE ''
    END,

    -- Separator after English when another configured language follows
    CASE
        WHEN BS.LANGUAGES LIKE '%English%'
             AND (
                 BS.LANGUAGES LIKE '%Hindi%'
                 OR EXISTS (
                     SELECT 1
                     FROM STRING_SPLIT(BS.LANGUAGES, '+')
                     WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
                       AND LTRIM(RTRIM(value)) <> ''
                 )
             )
        THEN '#'
        ELSE ''
    END,

    -- Hindi
    CASE 
        WHEN BS.LANGUAGES LIKE '%Hindi%' 
        THEN ISNULL(GM.MESSAGE_HINDI, '')
        ELSE ''
    END,

    -- Separator before Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN '#'
        ELSE ''
    END,

    -- Regional
    CASE
        WHEN EXISTS (
            SELECT 1
            FROM STRING_SPLIT(BS.LANGUAGES, '+')
            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi')
              AND LTRIM(RTRIM(value)) <> ''
        )
        THEN ISNULL(GM.MESSAGE_REGIONAL, '')
        ELSE ''
    END
) AS MSG,
			 GM.MESSAGE_CODE AS MST,
            FORMAT(GETDATE(),'HH:mm:ss') AS TOD,
            CASE WHEN ISNULL(RST_Soft_Reset, 0) = 1 THEN 'Y' ELSE 'N' END AS RST,
             STUFF(
                CONCAT(
                    CASE WHEN LANGUAGES LIKE '%English%' THEN '#E' ELSE '' END,
                    CASE WHEN LANGUAGES LIKE '%Hindi%' THEN '#H' ELSE '' END,
                    CASE WHEN EXISTS (
                            SELECT 1 FROM STRING_SPLIT(LANGUAGES, '+')
                            WHERE LTRIM(RTRIM(value)) NOT IN ('English', 'Hindi') AND LTRIM(RTRIM(value)) <> ''
                        ) THEN '#R' ELSE '' END
                ), 1, 1, ''
            ) AS LANG
        FROM BOARDSETTING BS
        LEFT JOIN FontSize FS ON FS.SIZE_ID = BS.FONT_SIZE
		LEFT JOIN DisplayEffect DE  ON DE.EFFECT_ID = BS.DISPLAY_EFFECT
		LEFT JOIN GENERALMESSAGE GM  ON GM.DISPLAY_STATUS = 1
        WHERE  BS.BOARD_IP = @DeviceIP;

 END


ELSE 
 BEGIN 
	SELECT
    '' AS TNO,
    '' AS TNE,
    '' AS TNH,
    '' AS TNR,
    '' AS ADF,
    '' AS SAT,
    '' AS SDT,
    '' AS PNO,
    '' AS STA,
    '' AS CCD,
    '' AS COL,
	'' AS TADB_SEND_DATA,
	'' AS CGDB_SEND_DATA  
	where 1 = 0;

	SELECT
    CAST('' AS VARCHAR(50)) AS TNO,
    CAST('' AS VARCHAR(200)) AS TNE,
    CAST('' AS VARCHAR(200)) AS TNH,
    CAST('' AS VARCHAR(200)) AS TNR,
    CAST('' AS VARCHAR(50)) AS ADF,
    CAST('' AS VARCHAR(20)) AS SAT,
    CAST('' AS VARCHAR(20)) AS SDT,
    CAST('' AS VARCHAR(20)) AS PNO,
    CAST('' AS VARCHAR(500)) AS STA,
    CAST('' AS VARCHAR(500)) AS CCD,
    CAST('' AS VARCHAR(1000)) AS COL
WHERE 1 = 0;
 END

END