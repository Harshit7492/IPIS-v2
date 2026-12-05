CREATE   PROCEDURE dbo.USP_GET_VENDOR_DETAILS
AS
BEGIN
    SET NOCOUNT ON;

    SELECT Id, VendorName, VendorCode, IsActive
    FROM dbo.Vendors
    ORDER BY VendorName;
END