


-- 3. USP_GET_ACTIVE_PLAYLIST_DATA
-- Supports optional @PlaylistType parameter ('TV' or 'OVD')
CREATE   PROCEDURE [dbo].[USP_GET_ACTIVE_PLAYLIST_DATA]
(
    @PlaylistType NVARCHAR(50) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ItemIDs NVARCHAR(MAX);
    DECLARE @StartDateTime DATETIME;
    DECLARE @EndDateTime DATETIME;
	DECLARE @TVLINECOUNT NVARCHAR;
	DECLARE @Repeat int;
	DECLARE @FlagRepeat int;

    SELECT TOP 1
        @ItemIDs = ItemIDs,
        @StartDateTime = StartDateTime,
        @EndDateTime = EndDateTime,
		@TVLINECOUNT = TVLINECOUNT,
		@FlagRepeat= FlagRepeat,
		@Repeat = Repeat
    FROM TrueColorPlaylist
    WHERE IsActive = 1
      AND IsDeleted = 0
      AND (@PlaylistType IS NULL OR PlaylistType = @PlaylistType)
    ORDER BY CASE WHEN PlaylistType = 'TV' THEN 0 ELSE 1 END, ID ASC;

    SELECT
        ID,
        AdvType,
        FilePath,
        PlayDuration,
        DisplayOrder,
        MessageEnglish,
        MessageHindi,
        MessageRegional,
        BottomMessage,
        ShowTime,
        RepeatCount,
		@Repeat AS Repeat,
		@FlagRepeat As FlagRepeat,
        @StartDateTime AS StartDateTime,
        @EndDateTime AS EndDateTime,
		@TVLINECOUNT AS TVLINECOUNT,
		 CONVERT(VARCHAR(23), GETDATE(), 121) AS CurrentTime

    FROM TrueColor
    WHERE ID IN
    (
        SELECT TRY_CAST(value AS INT)
        FROM STRING_SPLIT(ISNULL(@ItemIDs,''), ',')
        WHERE TRY_CAST(value AS INT) IS NOT NULL
    )
    AND IsDeleted = 0;
END;