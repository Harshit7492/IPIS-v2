
CREATE PROCEDURE [dbo].[USP_SAVE_UPDATE_BOARDSETTING]
    @HubId              INT,
    @NodeID             INT,
    @BoardId            INT,
    @BoardName          NVARCHAR(225),
    @Boardip            NVARCHAR(225),
    @BoardLine          INT,
    @BoardLocation      NVARCHAR(225),
    @PfNo               INT,
    @SELECTED_PF        NVARCHAR(225),
    @Plateformdata      NVARCHAR(225),
    @Languages          NVARCHAR(225),
    @BoardMessage       NVARCHAR(225),
    @DisplayEffect      NVARCHAR(225),
    @FontSize           INT,
    @BoardSize          NVARCHAR(225),
    @delayedTime        INT,
    @VideoType          NVARCHAR(225),
    @ScrollingSpeed     NVARCHAR(225),
    @letterGap          INT,
    @DisplayType        NVARCHAR(225),
    @IsActive           INT,
    @Intensity          NVARCHAR(225),
    @RST_Soft_Reset     BIT,
    @DTO                NVARCHAR(225),
    @MODULE_IPS         NVARCHAR(100),
    -- NEW parameters (3 new columns on BOARDSETTING) ----------------------
    @ShowManualMessages BIT = 1,   -- 3.8.4.3 default: show
    @ShowTime           BIT = 0,   -- default: hidden
    @ShowCoaches        BIT = 0    -- default: hidden
AS
BEGIN
    SET NOCOUNT ON;

    -- 3.8.4.1 – guard No. of Lines to 4..8
    IF @BoardLine IS NULL 
        SET @BoardLine = 4;

    IF @BoardId = 0
    BEGIN
        IF NOT EXISTS (SELECT 1 FROM BOARDSETTING WHERE BOARD_IP = @Boardip)
        BEGIN
            IF @HubId > 0
            BEGIN
                SELECT TOP 1 @PfNo = PF_ID
                FROM HUBCONFIG
                WHERE HUB_ID = @HubId;
            END

            INSERT INTO BOARDSETTING
            (
                HUB_ID, NODE_ID, BOARD_NAME, BOARD_IP, BOARD_LINE, BOARD_LOCATION,
                PF_NO, SELECTED_PF, PLATEFORM_DATA, LANGUAGES, BOTTOM_MESSAGE,
                DISPLAY_EFFECT, FONT_SIZE, BOARD_SIZE, DELAYTIME, VIDEO_TYPE,
                SCROLLING_SPEED, LETTER_GAP, DISPLAY_TYPE, IsActive, Intensity,
                RST_Soft_Reset, DTO, MODULE_IPS,
                SHOW_MANUAL_MESSAGES, SHOW_TIME, SHOW_COACHES
            )
            VALUES
            (
                @HubId, @NodeID, @BoardName, @Boardip, @BoardLine, @BoardLocation,
                @PfNo, @SELECTED_PF, @Plateformdata, @Languages, @BoardMessage,
                @DisplayEffect, @FontSize, @BoardSize, @delayedTime, @VideoType,
                @ScrollingSpeed, @letterGap, @DisplayType, 1, @Intensity,
                @RST_Soft_Reset, @DTO, @MODULE_IPS,
                @ShowManualMessages, @ShowTime, @ShowCoaches
            );

            SELECT 'Add Successfully' AS ResultMessage;
        END
        ELSE
        BEGIN
            SELECT 'Provided IP Already Exists!!' AS ResultMessage;
        END
    END
    ELSE
    BEGIN
        UPDATE BOARDSETTING
           SET HUB_ID               = @HubId,
               BOARD_IP             = @Boardip,
               BOARD_LINE           = @BoardLine,
               BOARD_LOCATION       = @BoardLocation,
               PF_NO                = @PfNo,
               SELECTED_PF          = @SELECTED_PF,
               PLATEFORM_DATA       = @Plateformdata,
               LANGUAGES            = @Languages,
               BOTTOM_MESSAGE       = @BoardMessage,
               DISPLAY_EFFECT       = @DisplayEffect,
               FONT_SIZE            = @FontSize,
               BOARD_SIZE           = @BoardSize,
               DELAYTIME            = @delayedTime,
               VIDEO_TYPE           = @VideoType,
               SCROLLING_SPEED      = @ScrollingSpeed,
               LETTER_GAP           = @letterGap,
               DISPLAY_TYPE         = @DisplayType,
               IsActive             = @IsActive,
               Intensity            = @Intensity,
               RST_Soft_Reset       = @RST_Soft_Reset,
               DTO                  = @DTO,
               MODULE_IPS           = @MODULE_IPS,
               SHOW_MANUAL_MESSAGES = @ShowManualMessages,
               SHOW_TIME            = @ShowTime,
               SHOW_COACHES         = @ShowCoaches
         WHERE BOARD_ID = @BoardId;

        SELECT 'Update Successfully!!' AS ResultMessage;
    END
END;