
CREATE PROCEDURE [dbo].[USP_ADD_UPDATE_TRAIN_FROM_NTES] 
@TrainNumber            VARCHAR(20),
@TrainNameEnglish       NVARCHAR(100),
@TrainNameHindi         NVARCHAR(100),
@TrainNameRegional      NVARCHAR(100),
@Origin                 VARCHAR(20),
@Destination            VARCHAR(20),
@VIA1_CODE              VARCHAR(20),
@VIA2_CODE              VARCHAR(20),
@VIA3_CODE              VARCHAR(20),
@VIA4_CODE              VARCHAR(20),
@ArrTime                VARCHAR(20),
@DepTime                VARCHAR(20),
@SArrTime               VARCHAR(20),
@SDepTime               VARCHAR(20),
@PfNo                   VARCHAR(10),
@Status                 VARCHAR(10),
@ShortTime              VARCHAR(20),
@TrainStatus            NVARCHAR(100),
@TrainType              NVARCHAR(50),
@LateStatus             NVARCHAR(50),
@TadbSend               int = 0,
@CoachPosition          NVARCHAR(100),
@Platformend            NVARCHAR(50), 
@TRAIN_CATEOGARY        NVARCHAR(50),
@ADFlag					NVARCHAR(10),
@stnSrNo				int,
@STD					date
AS
BEGIN
    SET NOCOUNT ON;
    
    -- Set default LateStatus if empty
    IF (ISNULL(@LateStatus, '') = '')
        SET @LateStatus = '00:00';
    
    -- Check if train exists in TRAIN_MASK table
    IF EXISTS (SELECT 1 FROM TRAIN_MASK WHERE TRAIN_NO = @TrainNumber)
    BEGIN
        -- Train is masked, do not insert or update
        SELECT 'Train is masked. No action taken.' AS Message, @TrainNumber AS TrainNumber;
        RETURN;
    END
    
    -- Train is not masked, proceed with insert or update
    IF NOT EXISTS (SELECT 1 FROM TRAINUPDATEDDATA WHERE Train_Number = @TrainNumber)
    BEGIN
        -- Insert new record
        INSERT INTO TRAINUPDATEDDATA(
            Train_Number,
            TRAIN_NAME_ENGLISH,
            TRAIN_NAME_HINDI,
            TRAIN_NAME_REGIONAL,
            ORIGIN_CODE,
            DESTINATION_CODE,
            VIA1_CODE,
            VIA2_CODE,
            VIA3_CODE,
            VIA4_CODE,
            ACTUAL_ARRIVAL_TIME,
            ACTUAL_DEPARTURE_TIME,
            SCHEDULE_ARRIVAL_TIME,
            SCHEDULE_DEPARTURE_TIME,
            SCHEDULE_PLATFORM_NUMBER,
            ACTUAL_PLATFORM_NUMBER,
            TRAIN_STATUS_CODE,
            TRAIN_SORT_TIME,
            TRAIN_DATE,
            TRAIN_STATUS_ENGLISH,
            TRAIN_TYPE,
            LATE,
            TADB_SEND_DATA,
            COACH_SEQUENCE,
            PLATFORM_END,
            TRAIN_CATEOGARY,
            CGDB_SEND_DATA,
            ADFlag,
            stnSrNo,
            STD
        ) 
        VALUES (
            @TrainNumber,
            @TrainNameEnglish,
            @TrainNameHindi,
            @TrainNameRegional,
            @Origin,
            @Destination,
            @VIA1_CODE,
            @VIA2_CODE,
            @VIA3_CODE,
            @VIA4_CODE,
            @ArrTime,
            @DepTime,
            @SArrTime,
            @SDepTime,
            @PfNo,
            @PfNo,
            @Status,
            @ShortTime,
            @ShortTime,
            @TrainStatus,
            @TrainType,
            @LateStatus,
            @TadbSend,
            @CoachPosition,
            @Platformend,
            @TRAIN_CATEOGARY,
            0,
            @ADFlag,
            @stnSrNo,
            @STD
        );
        
        SELECT 'Train added successfully.' AS Message, @TrainNumber AS TrainNumber;
    END 
    ELSE 
    BEGIN 
        -- Update existing record
        UPDATE TrainUpdatedData 
        SET 
            TRAIN_NAME_ENGLISH = @TrainNameEnglish,
            TRAIN_NAME_HINDI = @TrainNameHindi,
            TRAIN_NAME_REGIONAL = @TrainNameRegional,
            ORIGIN_CODE = @Origin,
            DESTINATION_CODE = @Destination,
            VIA1_CODE = @VIA1_CODE,
            VIA2_CODE = @VIA2_CODE,
            VIA3_CODE = @VIA3_CODE,
            VIA4_CODE = @VIA4_CODE,
            ACTUAL_ARRIVAL_TIME = @ArrTime,
            ACTUAL_DEPARTURE_TIME = @DepTime,
            SCHEDULE_ARRIVAL_TIME = @SArrTime,
            SCHEDULE_DEPARTURE_TIME = @SDepTime,
            ACTUAL_PLATFORM_NUMBER = @PfNo,
            TRAIN_STATUS_CODE = @Status,
            TRAIN_SORT_TIME = @ShortTime,
            TRAIN_STATUS_ENGLISH = @TrainStatus,
            TRAIN_TYPE = @TrainType,
            LATE = @LateStatus,
            COACH_SEQUENCE = @CoachPosition,
            TRAIN_CATEOGARY = @TRAIN_CATEOGARY,
            stnSrNo = @stnSrNo
        WHERE Train_Number = @TrainNumber;
        
        SELECT 'Train updated successfully.' AS Message, @TrainNumber AS TrainNumber;
    END 
END;