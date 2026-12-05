
CREATE PROCEDURE [dbo].[USP_ADD_UPDATE_MSG]
    @MESSAGE_ID INT,
    @MESSAGE_CODE NVARCHAR(50),
    @MESSAGE_ENGLISH NVARCHAR(500),
    @MESSAGE_HINDI NVARCHAR(500),
    @MESSAGE_REGIONAL NVARCHAR(500),
    @SOUND_ENGLISH NVARCHAR(200),
    @SOUND_HINDI NVARCHAR(200),
    @SOUND_REGIONAL NVARCHAR(200),
    @DISPLAY_STATUS INT,
    @REGIONAL_BITMAP NVARCHAR(MAX),
    @MESSAGE_FOR_DISPLAY INT,
    @LIVE_STATUS INT,
    @BottomMessageFont NVARCHAR(200)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- If this message is being made active,
        -- deactivate all other messages first.
        IF (@DISPLAY_STATUS = 1)
        BEGIN
            UPDATE GENERALMESSAGE
            SET DISPLAY_STATUS = 0
            WHERE MESSAGE_ID <> ISNULL(@MESSAGE_ID, 0);
        END

        -- UPDATE
        IF (@MESSAGE_ID > 0)
        BEGIN
            UPDATE GENERALMESSAGE
            SET MESSAGE_CODE        = @MESSAGE_CODE,
                MESSAGE_ENGLISH     = @MESSAGE_ENGLISH,
                MESSAGE_HINDI       = @MESSAGE_HINDI,
                MESSAGE_REGIONAL    = @MESSAGE_REGIONAL,
                SOUND_ENGLISH       = @SOUND_ENGLISH,
                SOUND_HINDI         = @SOUND_HINDI,
                SOUND_REGIONAL      = @SOUND_REGIONAL,
                DISPLAY_STATUS      = @DISPLAY_STATUS,
                REGIONAL_BITMAP     = @REGIONAL_BITMAP,
                MESSAGE_FOR_DISPLAY = @MESSAGE_FOR_DISPLAY,
                LIVE_STATUS         = @LIVE_STATUS,
                BottomMessageFont   = @BottomMessageFont
            WHERE MESSAGE_ID = @MESSAGE_ID;
        END

        -- INSERT
        ELSE
        BEGIN
            INSERT INTO GENERALMESSAGE
            (
                MESSAGE_CODE,
                MESSAGE_ENGLISH,
                MESSAGE_HINDI,
                MESSAGE_REGIONAL,
                SOUND_ENGLISH,
                SOUND_HINDI,
                SOUND_REGIONAL,
                DISPLAY_STATUS,
                REGIONAL_BITMAP,
                MESSAGE_FOR_DISPLAY,
                LIVE_STATUS,
                BottomMessageFont
            )
            VALUES
            (
                @MESSAGE_CODE,
                @MESSAGE_ENGLISH,
                @MESSAGE_HINDI,
                @MESSAGE_REGIONAL,
                @SOUND_ENGLISH,
                @SOUND_HINDI,
                @SOUND_REGIONAL,
                @DISPLAY_STATUS,
                @REGIONAL_BITMAP,
                @MESSAGE_FOR_DISPLAY,
                @LIVE_STATUS,
                @BottomMessageFont
            );

            SET @MESSAGE_ID = SCOPE_IDENTITY();
        END;

        COMMIT TRANSACTION;

        SELECT @MESSAGE_ID AS MESSAGE_ID;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH
END;