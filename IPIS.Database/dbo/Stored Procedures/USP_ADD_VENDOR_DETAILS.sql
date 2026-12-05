CREATE   PROCEDURE dbo.USP_ADD_VENDOR_DETAILS
    @VendorName NVARCHAR(255),
    @VendorCode NVARCHAR(100),
    @IsActive   BIT = 1
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Vendors WHERE VendorCode = @VendorCode)
        RETURN -1;   -- duplicate

    INSERT INTO dbo.Vendors (VendorName, VendorCode, IsActive)
    VALUES (@VendorName, @VendorCode, @IsActive);

    RETURN 0;   -- success
END