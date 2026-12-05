
CREATE   PROC [dbo].[USP_GET_BOARD_DETAILS_HEALTH]
(
    @boardtype NVARCHAR(225),
    @BOARD_IP NVARCHAR(255)
)
AS
BEGIN
    SET NOCOUNT ON;

    ------------------------------------------------------------
    -- Last 30 seconds cutoff
    ------------------------------------------------------------
    DECLARE @cutoff DATETIME = DATEADD(SECOND, -30, GETDATE());


    ------------------------------------------------------------
    -- TADB
    ------------------------------------------------------------
    IF @boardtype = 'TADB'
    BEGIN

        SELECT
            CASE
                WHEN EXISTS
                (
                    SELECT 1
                    FROM API_LIVE_DATA_LOG A WITH (NOLOCK)
                    WHERE A.LogTime >= @cutoff
                      AND
                      (
                            NULLIF(A.DeviceIP, '') = @BOARD_IP
                         OR NULLIF(A.DisplayIP, '') = @BOARD_IP
                      )
                )
                AND EXISTS
                (
                    SELECT 1
                    FROM TRAINUPDATEDDATA T WITH (NOLOCK)
                    WHERE T.TADB_SEND_DATA = 1
                )
                THEN 'TrainInfo'
                ELSE ''
            END AS TrainInfo,

            CASE
                WHEN EXISTS
                (
                    SELECT 1
                    FROM API_LIVE_DATA_LOG A WITH (NOLOCK)
                    WHERE A.LogTime >= @cutoff
                      AND
                      (
                            NULLIF(A.DeviceIP, '') = @BOARD_IP
                         OR NULLIF(A.DisplayIP, '') = @BOARD_IP
                      )
                )
                AND EXISTS
                (
                    SELECT 1
                    FROM GENERALMESSAGE G WITH (NOLOCK)
                    WHERE G.LIVE_STATUS = 1
                      AND G.DISPLAY_STATUS = 1
                )
                THEN 'Messages'
                ELSE ''
            END AS Messages;

        RETURN;
    END;

	   IF @boardtype = 'CGDB'
    BEGIN
        SELECT
            CASE
                WHEN EXISTS
                (
                    SELECT 1
                    FROM API_LIVE_DATA_LOG A WITH (NOLOCK)

                    CROSS APPLY OPENJSON(A.Json, '$.DisplayList')
                    WITH
                    (
                        Device NVARCHAR(50) '$.Device',
                        IP     NVARCHAR(255) '$.IP'
                    ) D

                    WHERE A.LogTime >= @cutoff
                      AND D.Device = 'CGDB'
                      AND D.IP = @BOARD_IP
                )
                AND EXISTS
                (
                    SELECT 1
                    FROM TRAINUPDATEDDATA T WITH (NOLOCK)
                    WHERE T.CGDB_SEND_DATA = 1
                )
                THEN 'TrainInfo'
                ELSE ''
            END AS TrainInfo,

            '' AS Messages;

        RETURN;
    END;
END;