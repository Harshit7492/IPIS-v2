CREATE PROCEDURE dbo.USP_SYNC_LEDMATRIX_FROM_APILOG
    @MaxRows INT = 500
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @RowsPerLine INT = 64;

    ;WITH src AS
    (
        SELECT TOP (@MaxRows)
               a.ID,
               a.HSR,
               a.LogTime,
               BoardIp   = LTRIM(RTRIM(COALESCE(NULLIF(a.DisplayIP,   ''), a.DeviceIP))),
               BoardName = LTRIM(RTRIM(COALESCE(NULLIF(a.DisplayType, ''), a.DeviceType))),
               PfNumber  = LTRIM(RTRIM(a.PF))
        FROM   dbo.API_LIVE_DATA_LOG AS a
        WHERE  a.HSR IS NOT NULL
          AND  LTRIM(RTRIM(a.HSR)) <> ''
          /* cheap pre-filter: only rows that look like fault tokens.
             'ALLOK' has no '-' so it never reaches the parser. */
          AND  a.HSR LIKE '%[SO]-L%R%C%'
        ORDER BY a.ID ASC
    ),
    xmlized AS
    (
        /* split on '#' via XML - works on SQL Server 2008+, unlike STRING_SPLIT */
        SELECT s.*,
               X = CAST('<i>' +
                        REPLACE(
                          REPLACE(
                            REPLACE(
                              REPLACE(s.HSR, '&', '&amp;'),
                            '<', '&lt;'),
                          '>', '&gt;'),
                        '#', '</i><i>') + '</i>' AS XML)
        FROM   src AS s
    ),
    tokens AS
    (
        SELECT x.ID, x.LogTime, x.BoardIp, x.BoardName, x.PfNumber,
               Token = LTRIM(RTRIM(n.i.value('.', 'NVARCHAR(200)')))
        FROM   xmlized AS x
               CROSS APPLY x.X.nodes('/i') AS n(i)
    ),
    parsed AS
    (
        SELECT t.ID, t.LogTime, t.BoardIp, t.BoardName, t.PfNumber,
               FaultChar = UPPER(LEFT(t.Token, 1)),
               Addr      = UPPER(SUBSTRING(t.Token, CHARINDEX('-', t.Token) + 1, 200))
        FROM   tokens AS t
        WHERE  CHARINDEX('-', t.Token) > 0
          AND  UPPER(LEFT(t.Token, 1)) IN ('S', 'O')
    ),
    pos AS
    (
        SELECT p.*,
               Lp = CHARINDEX('L', p.Addr),
               Rp = CHARINDEX('R', p.Addr),
               Cp = CHARINDEX('C', p.Addr)
        FROM   parsed AS p
    ),
    nums AS
    (
        SELECT q.ID, q.LogTime, q.BoardIp, q.BoardName, q.PfNumber, q.FaultChar,
               LedLine = TRY_CAST(SUBSTRING(q.Addr, q.Lp + 1, q.Rp - q.Lp - 1) AS INT),
               RowNo  = TRY_CAST(SUBSTRING(q.Addr, q.Rp + 1, q.Cp - q.Rp - 1) AS INT),
               ColNo  = TRY_CAST(SUBSTRING(q.Addr, q.Cp + 1, 10)              AS INT)
        FROM   pos AS q
        WHERE  q.Lp > 0 AND q.Rp > q.Lp AND q.Cp > q.Rp
    )
    INSERT INTO dbo.LOGLED_SHORT_OPEN
        (Board_ID, Board_IP, Board_Name, PF_Number, RowNumber, ColumnNumber, Description, logDate)
    SELECT  NULL,
            n.BoardIp,
            n.BoardName,
            NULLIF(n.PfNumber, ''),
            CASE WHEN n.LedLine > 1
                 THEN ((n.LedLine - 1) * @RowsPerLine) + n.RowNo
                 ELSE n.RowNo END,
            n.ColNo,
            CASE WHEN n.FaultChar = 'S' THEN N'Short' ELSE N'Open' END,
            n.LogTime
    FROM    nums AS n
    WHERE   n.LedLine IS NOT NULL
      AND   n.RowNo  IS NOT NULL
      AND   n.ColNo  IS NOT NULL
      AND   NOT EXISTS (SELECT 1
                        FROM   dbo.LOGLED_SHORT_OPEN AS e
                        WHERE  e.Board_IP = n.BoardIp
                          AND  e.logDate  = n.LogTime);

    DECLARE @Inserted INT = @@ROWCOUNT;

    /* ------------------------------------------------------------------------
       OPTIONAL board enrichment.
       Board_ID and the friendly Board_Name live in your board-settings table,
       which USP_GET_BOARDSETTING reads. I could not see that procedure, so the
       table name below is a placeholder - replace BOARDSETTING_TABLE with the
       real name and uncomment to fill Board_ID / Board_Name from it.

       UPDATE  l
       SET     l.Board_ID   = b.BOARD_ID,
               l.Board_Name = b.BOARD_NAME
       FROM    dbo.LOGLED_SHORT_OPEN AS l
               INNER JOIN dbo.BOARDSETTING_TABLE AS b
                       ON LTRIM(RTRIM(b.BOARD_IP)) = l.Board_IP
       WHERE   l.Board_ID IS NULL;
       ------------------------------------------------------------------------ */

    SELECT @Inserted AS RowsInserted;
END