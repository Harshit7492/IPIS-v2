CREATE   PROCEDURE [dbo].[USP_UPDATE_TRUE_COLOR]  
    @ID INT,
    @AdvType NVARCHAR(100),
    @FilePath NVARCHAR(MAX) = NULL,
	@RepeatCount INT,
    @MessageEnglish NVARCHAR(MAX) = NULL,
    @MessageHindi NVARCHAR(MAX) = NULL,
    @MessageRegional NVARCHAR(MAX) = NULL,
    @PlayDuration INT,
    @IsDeleted INT,
    @DisplayStatus BIT = 1,
    @BottomMessage BIT = 0,
    @ShowTime BIT = 0,
	@UserId NVARCHAR(50) = NULL,
    @UserName NVARCHAR(255) = NULL
AS  
BEGIN  
    SET NOCOUNT ON;  
  
    IF @ID = -1  
    BEGIN  
        DECLARE @NewID INT;  
  
        SELECT @NewID = ISNULL(MAX(ID), 0) + 1  
        FROM TrueColor;  
  
        INSERT INTO TrueColor  
        (  
            ID,
        AdvType,
        FilePath,
		RepeatCount,
        MessageEnglish,
        MessageHindi,
        MessageRegional,
        PlayDuration,
        IsDeleted,
        DisplayStatus,
        BottomMessage,
        ShowTime,
		UserId,
        UserName
        )  
        VALUES  
        (  
        @ID,
        @AdvType,
        @FilePath,
		@RepeatCount,
        @MessageEnglish,
        @MessageHindi,
        @MessageRegional,
        @PlayDuration,
        @IsDeleted,
        @DisplayStatus,
        @BottomMessage,
        @ShowTime,
		@UserId,
        @UserName
        );  
  
        SELECT 1;  
    END  
    ELSE  
    BEGIN  
        UPDATE TrueColor  
        SET  
            AdvType = @AdvType,  
            FilePath = @FilePath,
			RepeatCount= @RepeatCount,
            MessageEnglish = @MessageEnglish,
            MessageHindi = @MessageHindi,
			MessageRegional = @MessageRegional,
			PlayDuration= @PlayDuration,
			IsDeleted = @IsDeleted,
			DisplayStatus = @DisplayStatus,
			BottomMessage = @BottomMessage,
			ShowTime = @ShowTime,
			UserId = @UserId,
            UserName = @UserName
        WHERE ID = @ID;  
  
        SELECT @@ROWCOUNT;  
    END  
END;