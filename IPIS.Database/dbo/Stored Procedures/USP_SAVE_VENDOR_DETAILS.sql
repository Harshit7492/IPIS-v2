
CREATE PROCEDURE [dbo].[USP_SAVE_VENDOR_DETAILS]
    @Id          INT,
    @VendorName  NVARCHAR(255),
    @VendorCode  NVARCHAR(100),
    @IsActive    BIT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Duplicate VendorCode check (exclude current record when updating)
        IF EXISTS (
            SELECT 1
            FROM dbo.Vendors
            WHERE VendorCode = @VendorCode
              AND Id <> @Id
        )
        BEGIN
            ROLLBACK TRANSACTION;
            SELECT -1;   -- duplicate vendor code
            RETURN;
        END

        IF (@Id = 0)
        BEGIN
            -- Insert new vendor
            INSERT INTO dbo.Vendors (VendorName, VendorCode, IsActive)
            VALUES (@VendorName, @VendorCode, @IsActive);
        END
        ELSE
        BEGIN
            -- Update existing vendor
            UPDATE dbo.Vendors
               SET VendorName = @VendorName,
                   VendorCode = @VendorCode,
                   IsActive   = @IsActive
             WHERE Id = @Id;

            IF @@ROWCOUNT = 0
            BEGIN
                ROLLBACK TRANSACTION;
                SELECT -2;   -- record not found
                RETURN;
            END
        END

        COMMIT TRANSACTION;
        SELECT 0;            -- success
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT -9;           -- generic error
    END CATCH
END