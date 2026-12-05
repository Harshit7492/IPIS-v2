
CREATE   PROCEDURE [dbo].[USP_CREATE_SORTLED_MATRIX_DETAILS]
    @OnlyActiveBoards BIT = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Now       DATETIME = GETDATE();
    DECLARE @BoardRows INT = 0;
    DECLARE @CgdbRows  INT = 0;

    BEGIN TRY
        BEGIN TRANSACTION;

        /* ---------- 1. Boards: skip boards without an IP ---------- */
        ;WITH LatestApi AS
        (
            SELECT
                LTRIM(RTRIM(a.DeviceIP)) AS DeviceIP,
                a.PF,
                a.HSR,
                ROW_NUMBER() OVER
                (
                    PARTITION BY LTRIM(RTRIM(a.DeviceIP))
                    ORDER BY a.LogTime DESC, a.ID DESC
                ) AS rn
            FROM dbo.API_LIVE_DATA_LOG a
            WHERE NULLIF(LTRIM(RTRIM(a.DeviceIP)), '') IS NOT NULL
        )
        INSERT INTO dbo.LOGLED_SHORT_OPEN
        (
            Board_IP,
            Board_Name,
            PF_Number,
            ledMatrix,
            logDate
        )
        SELECT
            LTRIM(RTRIM(b.BOARD_IP)),
            b.BOARD_NAME,
            la.PF,
            la.HSR,
            @Now
        FROM dbo.BOARDSETTING b
        LEFT JOIN LatestApi la
            ON la.DeviceIP = LTRIM(RTRIM(b.BOARD_IP))
           AND la.rn = 1
        WHERE
            (@OnlyActiveBoards = 0 OR b.IsActive = 1)
            AND NULLIF(LTRIM(RTRIM(b.BOARD_IP)), '') IS NOT NULL;

        SET @BoardRows = @@ROWCOUNT;

        /* ---------- 2. CGDBs: skip coach configurations without an IP ---------- */
        ;WITH CgdbApi AS
        (
            SELECT
                LTRIM(RTRIM(d.IP)) AS IP,
                d.PF,
                d.HSR,
                a.LogTime,
                a.ID
            FROM dbo.API_LIVE_DATA_LOG a
            CROSS APPLY OPENJSON
            (
                CASE
                    WHEN ISJSON(a.Json) = 1 THEN a.Json
                    ELSE N'{}'
                END,
                '$.DisplayList'
            )
            WITH
            (
                IP  VARCHAR(20)    '$.IP',
                PF  VARCHAR(10)    '$.PF',
                HSR NVARCHAR(4000) '$.HSR'
            ) d
        ),
        LatestCgdb AS
        (
            SELECT
                IP,
                PF,
                HSR,
                ROW_NUMBER() OVER
                (
                    PARTITION BY IP
                    ORDER BY LogTime DESC, ID DESC
                ) AS rn
            FROM CgdbApi
            WHERE NULLIF(LTRIM(RTRIM(IP)), '') IS NOT NULL
        )
        INSERT INTO dbo.LOGLED_SHORT_OPEN
        (
            Board_IP,
            Board_Name,
            PF_Number,
            ledMatrix,
            logDate
        )
        SELECT
            LTRIM(RTRIM(c.IP)),
            'CGDB',
            ISNULL(lc.PF, c.PF_NO),
            lc.HSR,
            @Now
        FROM dbo.COACHCONFIGURATION c
        LEFT JOIN LatestCgdb lc
            ON lc.IP = LTRIM(RTRIM(c.IP))
           AND lc.rn = 1
        WHERE NULLIF(LTRIM(RTRIM(c.IP)), '') IS NOT NULL;

        SET @CgdbRows = @@ROWCOUNT;

        COMMIT TRANSACTION;

        /* ---------- 3. Return insertion counts ---------- */
        SELECT
            @BoardRows + @CgdbRows AS RowsInserted,
            @BoardRows AS BoardRows,
            @CgdbRows AS CgdbRows;

    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END