
CREATE PROCEDURE [dbo].[USP_INSERT_TRUE_COLOR]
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

    INSERT INTO dbo.TrueColor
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

    SELECT @@ROWCOUNT AS RowsAffected;
END;