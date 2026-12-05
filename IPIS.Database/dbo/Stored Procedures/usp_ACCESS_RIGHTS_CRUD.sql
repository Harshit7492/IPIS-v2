
CREATE PROCEDURE [dbo].[usp_ACCESS_RIGHTS_CRUD]
(
    @Action NVARCHAR(50),   -- INSERT, UPDATE, SELECT
    @ACCESS_ID INT = NULL,
    @USER_TYPE NVARCHAR(225) = NULL,
    @TRAIN_ENTRY INT = 0,
    @VDC INT = 0,
    @HUB_CONFIGURATION INT = 0,
    @GENERAL_MESSAGE INT = 0,
    @PLAY_ANNOUNCEMENT INT = 0,
    @REDUNDANT_PC INT = 0,
    @ADMIN_SETTINGS INT = 0,
    @CCTV_DISPLAY INT = 0,
    @USER_SETTING INT = 0,
    @TADB_CGDB_SEND INT = 0,
    @IsActive INT = 1
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @Action = 'INSERT'
        BEGIN
            INSERT INTO ACCESS_RIGHTS
            (
                USER_TYPE,
                TRAIN_ENTRY,
                VDC,
                HUB_CONFIGURATION,
                GENERAL_MESSAGE,
                PLAY_ANNOUNCEMENT,
                REDUNDANT_PC,
                ADMIN_SETTINGS,
                CCTV_DISPLAY,
                USER_SETTING,
                TADB_CGDB_SEND,
                IsActive
            )
            VALUES
            (
                @USER_TYPE,
                @TRAIN_ENTRY,
                @VDC,
                @HUB_CONFIGURATION,
                @GENERAL_MESSAGE,
                @PLAY_ANNOUNCEMENT,
                @REDUNDANT_PC,
                @ADMIN_SETTINGS,
                @CCTV_DISPLAY,
                @USER_SETTING,
                @TADB_CGDB_SEND,
                @IsActive
            );
        END

        ELSE IF @Action = 'UPDATE'
        BEGIN
            -- Update Access Rights
            UPDATE ACCESS_RIGHTS
            SET USER_TYPE          = @USER_TYPE,
                TRAIN_ENTRY        = @TRAIN_ENTRY,
                VDC                = @VDC,
                HUB_CONFIGURATION  = @HUB_CONFIGURATION,
                GENERAL_MESSAGE    = @GENERAL_MESSAGE,
                PLAY_ANNOUNCEMENT  = @PLAY_ANNOUNCEMENT,
                REDUNDANT_PC       = @REDUNDANT_PC,
                ADMIN_SETTINGS     = @ADMIN_SETTINGS,
                CCTV_DISPLAY       = @CCTV_DISPLAY,
                USER_SETTING       = @USER_SETTING,
                TADB_CGDB_SEND     = @TADB_CGDB_SEND,
                IsActive           = @IsActive
            WHERE ACCESS_ID = @ACCESS_ID;

            -- Update all users having the same Access ID
            UPDATE [dbo].[LOGINUSER]
            SET IsActive = @IsActive
            WHERE ACCESS_ID = @ACCESS_ID;
        END

        ELSE IF @Action = 'SELECT'
        BEGIN
            SELECT *
            FROM ACCESS_RIGHTS;
        END

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH

        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;

    END CATCH
END