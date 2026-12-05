CREATE PROCEDURE [dbo].[USP_GET_PLAYLIST_DATA]
(
    @PlaylistID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ItemIDs NVARCHAR(MAX);

    SELECT @ItemIDs = ItemIDs
    FROM TrueColorPlaylist
    WHERE ID = @PlaylistID
      AND IsDeleted = 0;

    SELECT
        ID,
        AdvType,
        FilePath,
        PlayDuration,
		MessageEnglish,
		MessageHindi,
		MessageRegional,
		DisplayStatus,
		BottomMessage,
		ShowTime,
		RepeatCount
    FROM TrueColor
    WHERE ID IN
    (
        SELECT TRY_CAST(value AS INT)
        FROM STRING_SPLIT(ISNULL(@ItemIDs,''), ',')
    )
    AND IsDeleted = 0;
END