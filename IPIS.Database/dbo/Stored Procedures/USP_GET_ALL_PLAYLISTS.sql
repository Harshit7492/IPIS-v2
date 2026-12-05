
CREATE PROCEDURE [dbo].[USP_GET_ALL_PLAYLISTS]
    @UserId NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ID,
        PlaylistName,
        PlaylistType,
        StartDateTime,
        EndDateTime,
        IsActive,
        IsDeleted,
        ItemIDs,
        Repeat,
		FlagRepeat,
        CreatedDate,
        UpdatedDate,
        UserId,
        UserName,
		TVLineCount
    FROM dbo.TrueColorPlaylist
    WHERE IsDeleted = 0
      AND UserId = @UserId
    ORDER BY CreatedDate ASC;
END