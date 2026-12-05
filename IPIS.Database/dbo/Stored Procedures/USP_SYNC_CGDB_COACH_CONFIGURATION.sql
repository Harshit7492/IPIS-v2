
/*
    CGDB coach IPs in COACHCONFIGURATION.
    IP = 10.0.{platform number}.{coach}

    Changes from the previous version:
    - @BOARD_ID / @HUB_ID: every CGDB coach row now stores the board (and hub) it belongs to.
    - Rows are managed per board (BOARD_ID), so deleting or re-saving a board only touches its own coaches.
    - Old rows saved before this change (BOARD_ID IS NULL) are matched only by @OLD_PF_NO, the PF value
      this board saved them with, so they are cleaned up on the next save / delete of that board
      without touching another board's old rows.
*/
CREATE PROCEDURE [dbo].[USP_SYNC_CGDB_COACH_CONFIGURATION]
    @PF_NO       INT,
    @SELECTED_PF VARCHAR(MAX) = NULL,
    @OLD_PF_NO   INT          = NULL,
    @DELETE_ALL  BIT          = 0,
    @BOARD_ID    INT          = NULL,
    @HUB_ID      INT          = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @PF_NO IS NULL
    BEGIN
        RAISERROR('PF_NO is required.', 16, 1);
        RETURN;
    END;

    DECLARE @Pf    VARCHAR(10) = CAST(@PF_NO AS VARCHAR(10));
    DECLARE @OldPf VARCHAR(10) = CAST(@OLD_PF_NO AS VARCHAR(10));
    DECLARE @Inserted INT = 0, @Updated INT = 0, @Deleted INT = 0;

    /* ---------- Board deleted: remove its coach rows ---------- */
    IF @DELETE_ALL = 1
    BEGIN
        DELETE FROM dbo.COACHCONFIGURATION
        WHERE PORT_TYPE = 'CGDB'
          AND (
                (@BOARD_ID IS NOT NULL AND BOARD_ID = @BOARD_ID)                    -- rows of this board
             OR (BOARD_ID IS NULL AND @OldPf IS NOT NULL AND PF_NO = @OldPf)        -- old rows, old PF value
              );

        SET @Deleted = @@ROWCOUNT;

        SELECT @Inserted AS Inserted, @Updated AS Updated, @Deleted AS Deleted;
        RETURN;
    END;

    /* ---------- Coach list from SELECTED_PF ---------- */
    SET @SELECTED_PF = REPLACE(ISNULL(@SELECTED_PF, ''), ' ', '');

    IF @SELECTED_PF LIKE '%[^0-9+,]%'
    BEGIN
        RAISERROR('SELECTED_PF may contain only digits, + and commas.', 16, 1);
        RETURN;
    END;

    DECLARE @Coach TABLE
    (
        COACH_NO    INT         NOT NULL,
        PORT_NUMBER INT         NOT NULL,
        IP          VARCHAR(20) NOT NULL PRIMARY KEY
    );

    IF LEN(@SELECTED_PF) > 0
    BEGIN
        DECLARE @Xml XML = CAST('<c>' + REPLACE(@SELECTED_PF, ',', '</c><c>') + '</c>' AS XML);

        WITH Items AS
        (
            SELECT T.c.value('.', 'VARCHAR(50)') AS Item
            FROM @Xml.nodes('/c') AS T(c)
        ),
        Parts AS
        (
            SELECT
                CASE WHEN CHARINDEX('+', Item) > 0 THEN LEFT(Item, CHARINDEX('+', Item) - 1) ELSE '0' END AS PortText,
                CASE WHEN CHARINDEX('+', Item) > 0 THEN SUBSTRING(Item, CHARINDEX('+', Item) + 1, 50) ELSE Item END AS CoachText
            FROM Items
            WHERE Item <> ''
        ),
        Clean AS
        (
            SELECT
                CASE WHEN PortText <> '' AND PortText NOT LIKE '%[^0-9]%' AND LEN(PortText) <= 9
                     THEN CAST(PortText AS INT) ELSE 0 END AS PortNo,
                CASE WHEN CoachText <> '' AND CoachText NOT LIKE '%[^0-9]%' AND LEN(CoachText) <= 9
                     THEN CAST(CoachText AS INT) ELSE NULL END AS CoachNo
            FROM Parts
        )
        INSERT INTO @Coach (COACH_NO, PORT_NUMBER, IP)
        SELECT CoachNo,
               MIN(PortNo),
               '10.0.' + @Pf + '.' + CAST(CoachNo AS VARCHAR(10))
        FROM Clean
        WHERE CoachNo > 0
        GROUP BY CoachNo;
    END;

    /* Nothing valid to save: never wipe the platform */
    IF NOT EXISTS (SELECT 1 FROM @Coach)
    BEGIN
        SELECT @Inserted AS Inserted, @Updated AS Updated, @Deleted AS Deleted;
        RETURN;
    END;

    BEGIN TRAN;

    /* Coaches no longer on this board (removed coaches, or the board moved to another platform) */
    DELETE c
    FROM dbo.COACHCONFIGURATION c
    WHERE c.PORT_TYPE = 'CGDB'
      AND (
            (@BOARD_ID IS NOT NULL AND c.BOARD_ID = @BOARD_ID)
         OR (c.BOARD_ID IS NULL AND @OldPf IS NOT NULL AND c.PF_NO = @OldPf)
          )
      AND NOT EXISTS (SELECT 1 FROM @Coach x WHERE x.IP = c.IP);

    SET @Deleted = @@ROWCOUNT;

    /* Existing coach IPs: platform / port / board / hub up to date */
    UPDATE c
    SET c.PF_NO       = @Pf,
        c.PORT_NUMBER = x.PORT_NUMBER,
        c.BOARD_ID    = @BOARD_ID,
        c.HUB_ID      = @HUB_ID
    FROM dbo.COACHCONFIGURATION c
    JOIN @Coach x ON x.IP = c.IP
    WHERE c.PORT_TYPE = 'CGDB'
      AND (   c.PF_NO IS NULL OR c.PF_NO <> @Pf
           OR c.PORT_NUMBER IS NULL OR c.PORT_NUMBER <> x.PORT_NUMBER
           OR ISNULL(c.BOARD_ID, -1) <> ISNULL(@BOARD_ID, -1)
           OR ISNULL(c.HUB_ID, -1)   <> ISNULL(@HUB_ID, -1));

    SET @Updated = @@ROWCOUNT;

    /* New coaches (an IP is stored only once, as in USP_ADD_COACH_CONFIGURATION) */
    DECLARE @MaxSrNo INT =
        (SELECT ISNULL(MAX(SR_NO), 0) FROM dbo.COACHCONFIGURATION WITH (UPDLOCK, HOLDLOCK));

    INSERT INTO dbo.COACHCONFIGURATION (SR_NO, PORT_TYPE, PORT_NUMBER, PF_NO, IP, BOARD_ID, HUB_ID)
    SELECT @MaxSrNo + ROW_NUMBER() OVER (ORDER BY x.COACH_NO),
           'CGDB',
           x.PORT_NUMBER,
           @Pf,
           x.IP,
           @BOARD_ID,
           @HUB_ID
    FROM @Coach x
    WHERE NOT EXISTS (SELECT 1 FROM dbo.COACHCONFIGURATION c WHERE c.IP = x.IP);

    SET @Inserted = @@ROWCOUNT;

    COMMIT;

    SELECT @Inserted AS Inserted, @Updated AS Updated, @Deleted AS Deleted;
END