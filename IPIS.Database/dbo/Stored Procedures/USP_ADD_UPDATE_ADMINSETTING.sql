CREATE PROCEDURE [dbo].[USP_ADD_UPDATE_ADMINSETTING]
(
    @AUTO_LINK_CHECK          INT,
    @RUNNING_STATION_NAME     NVARCHAR(225),
    @ANNC_LANGUAGE            NVARCHAR(225),
    @TOTAL_PLATFORM_DISPLAYED INT,
    @RESET_STATE              INT,
    @CHECK_SCHEDULE           NVARCHAR(225),
    @AUTO_INTENSITY           INT,
    @SET_Day_Time             NVARCHAR(225),
    @SET_Night_Time           NVARCHAR(225),
    @SET_Day_Intensity        NVARCHAR(225),
    @SET_Night_Intensity      NVARCHAR(225),
    @Ethernet_Port            INT, 
    @Auto_Announce            INT,
    @Total_Coach              INT,
    @PASS_KEY                 NVARCHAR(225),
    @STATION_CODE             NVARCHAR(225),
    @IsNtesAutoUpdate         BIT,
    @NtesTimeMin              INT,
    @CAP_PASSKEY              NVARCHAR(225),
    @CAP_Name                 NVARCHAR(225),
    @STATION_LANGUAGES        NVARCHAR(225),
    @Ismaster                 INT,
    @DEFAULT_MAINT_START      TIME = NULL,
    @DEFAULT_MAINT_END        TIME = NULL,
    @MAINT_START_TIME         TIME = NULL,
    @MAINT_END_TIME           TIME = NULL,
    @USE_DEFAULT_MAINT        BIT = 1
)
AS
BEGIN
    SET NOCOUNT ON; 
    IF EXISTS (SELECT 1 FROM AdminSetting)
    BEGIN 
        UPDATE AdminSetting
        SET 
            AUTO_LINK_CHECK          = @AUTO_LINK_CHECK,
            RUNNING_STATION_NAME     = @RUNNING_STATION_NAME,
            ANNC_LANGUAGE            = @ANNC_LANGUAGE,
            TOTAL_PLATFORM_DISPLAYED = @TOTAL_PLATFORM_DISPLAYED,
            RESET_STATE              = @RESET_STATE,
            CHECK_SCHEDULE           = @CHECK_SCHEDULE,
            AUTO_INTENSITY           = @AUTO_INTENSITY,
            SET_Day_Time             = @SET_Day_Time,
            SET_Night_Time           = @SET_Night_Time,
            SET_Day_Intensity        = @SET_Day_Intensity,
            SET_Night_Intensity      = @SET_Night_Intensity,
            Ethernet_Port            = @Ethernet_Port, 
            Auto_Announce            = @Auto_Announce,
            Total_Coach              = @Total_Coach,
            PASS_KEY                 = @PASS_KEY,
            STATION_CODE             = @STATION_CODE,
            IsNtesAutoUpdate         = @IsNtesAutoUpdate,
            NtesTimeMin              = @NtesTimeMin,
            CAP_PASSKEY				 = @CAP_PASSKEY,
            CAP_Name                 = @CAP_Name,
            STATION_LANGUAGES        = @STATION_LANGUAGES,
            IsMaster                 = @Ismaster,
            DEFAULT_MAINT_START      = @DEFAULT_MAINT_START,
            DEFAULT_MAINT_END        = @DEFAULT_MAINT_END,
            MAINT_START_TIME         = @MAINT_START_TIME,
            MAINT_END_TIME           = @MAINT_END_TIME,
            USE_DEFAULT_MAINT        = @USE_DEFAULT_MAINT
        WHERE Sr_No = (SELECT TOP 1 Sr_No FROM AdminSetting ORDER BY Sr_No);
    END
    ELSE
    BEGIN 
        INSERT INTO AdminSetting
        (
            AUTO_LINK_CHECK,
            RUNNING_STATION_NAME,
            ANNC_LANGUAGE,
            TOTAL_PLATFORM_DISPLAYED,
            RESET_STATE,
            CHECK_SCHEDULE,
            AUTO_INTENSITY,
            SET_Day_Time,
            SET_Night_Time,
            SET_Day_Intensity,
            SET_Night_Intensity,
            Ethernet_Port, 
            Auto_Announce,
            Total_Coach,
            PASS_KEY,
            STATION_CODE,
            IsNtesAutoUpdate,
            NtesTimeMin,
            CAP_PASSKEY,
            CAP_Name,
            STATION_LANGUAGES,
            IsMaster,
            DEFAULT_MAINT_START,
            DEFAULT_MAINT_END,
            MAINT_START_TIME,
            MAINT_END_TIME,
            USE_DEFAULT_MAINT
        )
        VALUES
        (
            @AUTO_LINK_CHECK,
            @RUNNING_STATION_NAME,
            @ANNC_LANGUAGE,
            @TOTAL_PLATFORM_DISPLAYED,
            @RESET_STATE,
            @CHECK_SCHEDULE,
            @AUTO_INTENSITY,
            @SET_Day_Time,
            @SET_Night_Time,
            @SET_Day_Intensity,
            @SET_Night_Intensity,
            @Ethernet_Port, 
            @Auto_Announce,
            @Total_Coach,
            @PASS_KEY,
            @STATION_CODE,
            @IsNtesAutoUpdate,
            @NtesTimeMin,
            @CAP_PASSKEY,
            @CAP_Name,
            @STATION_LANGUAGES,
            @Ismaster,
            @DEFAULT_MAINT_START,
            @DEFAULT_MAINT_END,
            @MAINT_START_TIME,
            @MAINT_END_TIME,
            @USE_DEFAULT_MAINT
        );
    END
    SELECT 1 AS Result;
END