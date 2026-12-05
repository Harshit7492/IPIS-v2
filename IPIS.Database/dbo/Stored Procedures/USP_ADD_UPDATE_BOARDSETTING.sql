CREATE PROCEDURE USP_ADD_UPDATE_BOARDSETTING
(
    @BOARD_ID            INT = 0,
    @BoardPortNo         INT = NULL,
    @HUB_ID              INT = NULL,
    @BOARD_NAME          NVARCHAR(100) = NULL,
    @HubName             NVARCHAR(100) = NULL,
    @HubPortNo           SMALLINT = NULL,
    @BOARD_LINE          INT = NULL,
    @BOARD_LOCATION      NVARCHAR(200) = NULL,
    @PF                  NVARCHAR(50) = NULL,
    @PF1                 NVARCHAR(50) = NULL,
    @PF2                 NVARCHAR(50) = NULL,
    @PF3                 NVARCHAR(50) = NULL,
    @PF4                 NVARCHAR(50) = NULL,
    @PF5                 NVARCHAR(50) = NULL,
    @PF6                 NVARCHAR(50) = NULL,
    @PF7                 NVARCHAR(50) = NULL,
    @PF8                 NVARCHAR(50) = NULL,
    @PF9                 NVARCHAR(50) = NULL,
    @PF10                NVARCHAR(50) = NULL,
    @PF11                NVARCHAR(50) = NULL,
    @PF12                NVARCHAR(50) = NULL,
    @PF13                NVARCHAR(50) = NULL,
    @PF14                NVARCHAR(50) = NULL,
    @PF15                NVARCHAR(50) = NULL,
    @PF16                NVARCHAR(50) = NULL,
    @DISPLAY_EFFECT      NVARCHAR(100) = NULL,
    @FONT_SIZE           INT = NULL,
    @BOARD_SIZE          NVARCHAR(50) = NULL,
    @DISPLAY_INFORMATION NVARCHAR(200) = NULL,
    @DISPLAY_TIME        INT = NULL,
    @LANGUAGE_HINDI      NVARCHAR(200) = NULL,
    @LANGUAGE_ENGLISH    NVARCHAR(200) = NULL,
    @LANGUAGE_REGIONAL   NVARCHAR(200) = NULL,
    @BOARD_MESSAGE       NVARCHAR(500) = NULL,
    @VIDEO_TYPE          NVARCHAR(50) = NULL,
    @LETTER_GAP          NVARCHAR(50) = NULL,
    @SCROLLING_SPEED     NVARCHAR(50) = NULL,
    @DEFAULT_DATA        NVARCHAR(200) = NULL,
    @INTENSITY           NVARCHAR(50) = NULL,
    @RESET_STATE         NVARCHAR(50) = NULL,
    @IP_CONFIG           NVARCHAR(100) = NULL,
    @IS_Zigbee           NVARCHAR(50) = NULL,
    @TrainText           NVARCHAR(500) = NULL,
    @BottomMessage       NVARCHAR(500) = NULL,
    @PortType            VARCHAR(50) = NULL,
    @IsActive            INT = 1
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @errorMsg INT = 0;

    BEGIN TRY
        IF @BOARD_ID = 0
        BEGIN
            INSERT INTO BOARDSETTING
            (
                BoardPortNo, HUB_ID, BOARD_NAME, HubName, HubPortNo, BOARD_LINE,
                BOARD_LOCATION, PF, PF1, PF2, PF3, PF4, PF5, PF6, PF7, PF8, PF9, PF10,
                PF11, PF12, PF13, PF14, PF15, PF16, DISPLAY_EFFECT, FONT_SIZE, BOARD_SIZE,
                DISPLAY_INFORMATION, DISPLAY_TIME, LANGUAGE_HINDI, LANGUAGE_ENGLISH,
                LANGUAGE_REGIONAL, BOARD_MESSAGE, VIDEO_TYPE, LETTER_GAP, SCROLLING_SPEED,
                DEFAULT_DATA, INTENSITY, RESET_STATE, IP_CONFIG, IS_Zigbee, TrainText,
                BottomMessage, PortType, IsActive
            )
            VALUES
            (
                @BoardPortNo, @HUB_ID, @BOARD_NAME, @HubName, @HubPortNo, @BOARD_LINE,
                @BOARD_LOCATION, @PF, @PF1, @PF2, @PF3, @PF4, @PF5, @PF6, @PF7, @PF8, @PF9, @PF10,
                @PF11, @PF12, @PF13, @PF14, @PF15, @PF16, @DISPLAY_EFFECT, @FONT_SIZE, @BOARD_SIZE,
                @DISPLAY_INFORMATION, @DISPLAY_TIME, @LANGUAGE_HINDI, @LANGUAGE_ENGLISH,
                @LANGUAGE_REGIONAL, @BOARD_MESSAGE, @VIDEO_TYPE, @LETTER_GAP, @SCROLLING_SPEED,
                @DEFAULT_DATA, @INTENSITY, @RESET_STATE, @IP_CONFIG, @IS_Zigbee, @TrainText,
                @BottomMessage, @PortType, @IsActive
            );

            SET @errorMsg = 1; 
        END
        ELSE
        BEGIN
            UPDATE BOARDSETTING
            SET 
                BoardPortNo = @BoardPortNo,
                HUB_ID = @HUB_ID,
                BOARD_NAME = @BOARD_NAME,
                HubName = @HubName,
                HubPortNo = @HubPortNo,
                BOARD_LINE = @BOARD_LINE,
                BOARD_LOCATION = @BOARD_LOCATION,
                PF = @PF, PF1 = @PF1, PF2 = @PF2, PF3 = @PF3, PF4 = @PF4, PF5 = @PF5,
                PF6 = @PF6, PF7 = @PF7, PF8 = @PF8, PF9 = @PF9, PF10 = @PF10,
                PF11 = @PF11, PF12 = @PF12, PF13 = @PF13, PF14 = @PF14,
                PF15 = @PF15, PF16 = @PF16,
                DISPLAY_EFFECT = @DISPLAY_EFFECT,
                FONT_SIZE = @FONT_SIZE,
                BOARD_SIZE = @BOARD_SIZE,
                DISPLAY_INFORMATION = @DISPLAY_INFORMATION,
                DISPLAY_TIME = @DISPLAY_TIME,
                LANGUAGE_HINDI = @LANGUAGE_HINDI,
                LANGUAGE_ENGLISH = @LANGUAGE_ENGLISH,
                LANGUAGE_REGIONAL = @LANGUAGE_REGIONAL,
                BOARD_MESSAGE = @BOARD_MESSAGE,
                VIDEO_TYPE = @VIDEO_TYPE,
                LETTER_GAP = @LETTER_GAP,
                SCROLLING_SPEED = @SCROLLING_SPEED,
                DEFAULT_DATA = @DEFAULT_DATA,
                INTENSITY = @INTENSITY,
                RESET_STATE = @RESET_STATE,
                IP_CONFIG = @IP_CONFIG,
                IS_Zigbee = @IS_Zigbee,
                TrainText = @TrainText,
                BottomMessage = @BottomMessage,
                PortType = @PortType,
                IsActive = @IsActive
            WHERE BOARD_ID = @BOARD_ID;

            SET @errorMsg = 1;  
        END
    END TRY
    BEGIN CATCH
        SET @errorMsg = 0;  
    END CATCH

    SELECT @errorMsg AS Msg;
END