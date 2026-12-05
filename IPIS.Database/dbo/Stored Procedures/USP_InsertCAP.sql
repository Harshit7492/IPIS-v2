
CREATE PROCEDURE USP_InsertCAP
(
    @Identifier NVARCHAR(100),
    @AlarmType NVARCHAR(50),
    @Message NVARCHAR(MAX) = NULL,
    @Audio_Path NVARCHAR(255) = NULL,
    @StartDateTime DATETIME = NULL,
    @EndDateTime DATETIME = NULL,
    @EvenStatus INT = 0,
    @PauseTime DATETIME = NULL,
    @Displaycount INT = 0,
    @AnnounceCount INT = 0,
    @Validatetime DATETIME = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO CAP
    (
        Identifier,
        AlarmType,
        Message,
        Audio_Path,
        StartDateTime,
        EndDateTime,
        EvenStatus,
        PauseTime,
        Displaycount,
        AnnounceCount,
        Validatetime
    )
    VALUES
    (
        @Identifier,
        @AlarmType,
        @Message,
        @Audio_Path,
        @StartDateTime,
        @EndDateTime,
        @EvenStatus,
        @PauseTime,
        @Displaycount,
        @AnnounceCount,
        @Validatetime
    );
END