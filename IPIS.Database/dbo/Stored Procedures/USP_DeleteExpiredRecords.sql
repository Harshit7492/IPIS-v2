CREATE PROCEDURE [dbo].[USP_DeleteExpiredRecords]
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Delete old announcement logs
        DELETE FROM dbo.LOGANNOUNCE
        WHERE LOG_DATE < DATEADD(DAY, -45, GETDATE());

        -- Delete old coach sequence logs
        DELETE FROM dbo.LOGCOACHSEQUENCE
        WHERE LOG_DATE < DATEADD(DAY, -45, GETDATE());

        -- Delete old display board logs
        DELETE FROM dbo.LOGDISPLAYBOARD
        WHERE LOG_DATE < DATEADD(DAY, -45, GETDATE());

        -- Delete old VDC logs
        DELETE FROM dbo.LOGVDC
        WHERE LOG_DATE < DATEADD(DAY, -45, GETDATE());

        -- Delete old user login history
        DELETE FROM dbo.UserLoginHistory
        WHERE LogInDateTime < DATEADD(DAY, -45, GETDATE());

		DELETE FROM dbo.LOGLED_SHORT_OPEN
        WHERE logDate < DATEADD(DAY, -45, GETDATE());
		

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;