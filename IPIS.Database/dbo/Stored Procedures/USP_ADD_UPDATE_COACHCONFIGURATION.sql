
CREATE   PROCEDURE dbo.USP_ADD_UPDATE_COACHCONFIGURATION
(
    @IP              NVARCHAR(50),
    @DEVICE_ASSET_ID NVARCHAR(100),
    @FIRMWARE_ID     NVARCHAR(100),
    @INTENSITY       INT,
    @PORT_NO         NVARCHAR(100),
    @DTO             INT
)
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE dbo.COACHCONFIGURATION
    SET
        DEVICE_ASSET_ID = @DEVICE_ASSET_ID,
        FIRMWARE_ID     = @FIRMWARE_ID,
        INTENSITY       = @INTENSITY,
        PORT_NO         = @PORT_NO,
        DTO             = @DTO
    WHERE
        LTRIM(RTRIM(IP)) = LTRIM(RTRIM(@IP))
        AND PORT_TYPE = 'CGDB';

    IF @@ROWCOUNT > 0
        SELECT 'Updated Successfully' AS Message;
    ELSE
        SELECT 'IP address not found' AS Message;
END;