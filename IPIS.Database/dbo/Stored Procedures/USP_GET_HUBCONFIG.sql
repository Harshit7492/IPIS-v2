
CREATE PROC [dbo].[USP_GET_HUBCONFIG]
    @hubid INT
AS
BEGIN
    SET NOCOUNT ON;

    -- Update Health_Status based on API live log
    UPDATE H
    SET H.Health_Status =
        CASE
            WHEN NULLIF(L.DeviceIP, '') IS NOT NULL
                 AND L.LogTime IS NOT NULL
                 AND L.LogTime >= DATEADD(SECOND, -60, GETDATE())
            THEN 1
            ELSE 0
        END
    FROM HUBCONFIG H
    OUTER APPLY
    (
        SELECT TOP 1
            A.DeviceIP,
            A.LogTime
        FROM API_LIVE_DATA_LOG A WITH (NOLOCK)
        WHERE NULLIF(A.DeviceIP, '') IS NOT NULL
          AND A.DeviceIP = H.HUB_IP
          AND A.LogTime IS NOT NULL
        ORDER BY A.LogTime DESC
    ) L;

    -- Return data
    IF @hubid = 0
    BEGIN
        SELECT
            ID,
            HUB_ID,
            NODE_NAME,
            PF_ID,
            HUB_IP,
            STATUS,
            Health_Status
        FROM HUBCONFIG WITH (NOLOCK);
    END
    ELSE
    BEGIN
        SELECT
            ID,
            HUB_ID,
            NODE_NAME,
            PF_ID,
            HUB_IP,
            STATUS,
            Health_Status
        FROM HUBCONFIG WITH (NOLOCK)
        WHERE ID = @hubid;
    END
END