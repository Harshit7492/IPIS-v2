
 

 CREATE PROCEDURE USP_UPSERT_API_LIVE_DATA_LOG
(
    @VendorName NVARCHAR(50),
    @DeviceType NVARCHAR(20),
    @DeviceIP NVARCHAR(50),
    @DisplayType NVARCHAR(20) = NULL,
    @DisplayIP NVARCHAR(50) = NULL,
    @PF NVARCHAR(10) = NULL,
    @HSR NVARCHAR(MAX) = NULL,
    @INT NVARCHAR(10) = NULL,
    @IsPDC int,
    @Json NVARCHAR(MAX)
)
AS
BEGIN
    SET NOCOUNT ON; 
    IF EXISTS (
        SELECT 1 
        FROM API_LIVE_DATA_LOG
        WHERE DeviceType = @DeviceType
          AND DeviceIP = @DeviceIP
          AND ISNULL(DisplayType,'') = ISNULL(@DisplayType,'')
          AND ISNULL(DisplayIP,'') = ISNULL(@DisplayIP,'')
    )
    BEGIN 
        UPDATE API_LIVE_DATA_LOG
        SET 
            HSR = @HSR,
            LogTime = GETDATE()
        WHERE DeviceType = @DeviceType
          AND DeviceIP = @DeviceIP
          AND ISNULL(DisplayType,'') = ISNULL(@DisplayType,'')
          AND ISNULL(DisplayIP,'') = ISNULL(@DisplayIP,'');
    END
    ELSE
    BEGIN 
        INSERT INTO API_LIVE_DATA_LOG
        (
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
        )
        VALUES
        (
            @VendorName,
            @DeviceType,
            @DeviceIP,
            @DisplayType,
            @DisplayIP,
            @PF,
            @HSR,
            @INT,
            @IsPDC,
            @Json,
            GETDATE()
        );
    END
END