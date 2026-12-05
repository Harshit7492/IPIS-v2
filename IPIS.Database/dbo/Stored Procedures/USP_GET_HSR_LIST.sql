
CREATE PROCEDURE [dbo].[USP_GET_HSR_LIST]
    @DeviceType NVARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ID,
        VendorName,
        DeviceType,
        DeviceIP,
        DisplayType,
        DisplayIP,
        PF,
        HSR,
        INT,
        IsPDC,
        Json,
        LogTime
    FROM API_LIVE_DATA_LOG
    WHERE HSR IS NOT NULL
      AND LTRIM(RTRIM(HSR)) <> ''
      AND DeviceType = @DeviceType
    ORDER BY LogTime DESC;
END