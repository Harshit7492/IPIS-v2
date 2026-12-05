CREATE PROCEDURE [dbo].[USP_GET_PLAYLIST_DATA_OVD]
    @PlaylistType VARCHAR(10) = 'VDB'
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ItemIDs NVARCHAR(MAX);
	DECLARE @FlagRepeat INT;
	DECLARE @RepeatCount INT;
    DECLARE @StartDateTime DATETIME;
    DECLARE @EndDateTime DATETIME;
    DECLARE @BoardName NVARCHAR(100) =
        CASE WHEN @PlaylistType = 'AVD'
             THEN 'Advance Video Display Board'
             ELSE 'Video Display Board' END;

    SELECT TOP 1
        @ItemIDs = ItemIDs,
        @StartDateTime = StartDateTime,
		@FlagRepeat= FlagRepeat,
		@RepeatCount = Repeat,
        @EndDateTime = EndDateTime
    FROM TrueColorPlaylist
    WHERE IsActive = 1
      AND PlaylistType = @PlaylistType
    ORDER BY ID ASC;
	
    SELECT
        TC.ID, TC.AdvType, TC.FilePath, TC.PlayDuration,
        TC.MessageEnglish, TC.MessageHindi, TC.MessageRegional,
        TC.DisplayStatus, TC.BottomMessage, TC.ShowTime, TC.RepeatCount,
		@RepeatCount as Repeat,
		@FlagRepeat as FlagRepeat,
        @StartDateTime AS StartDateTime,
        @EndDateTime AS EndDateTime
    FROM TrueColor TC
    WHERE TC.ID IN
    (
        SELECT TRY_CAST(value AS INT)
        FROM STRING_SPLIT(ISNULL(@ItemIDs, ''), ',')
        WHERE TRY_CAST(value AS INT) IS NOT NULL
    )
    AND TC.IsDeleted = 0
    ORDER BY CHARINDEX(
        ',' + CAST(TC.ID AS VARCHAR(20)) + ',',
        ',' + ISNULL(@ItemIDs, '') + ',');

    SELECT * FROM BoardSetting WHERE Board_Name = @BoardName;

    SELECT * FROM OVDLINECOLORS;
END