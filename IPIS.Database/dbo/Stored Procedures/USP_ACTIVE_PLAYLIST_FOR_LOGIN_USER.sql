
CREATE   PROCEDURE [dbo].[USP_ACTIVE_PLAYLIST_FOR_LOGIN_USER]
    @UserId NVARCHAR(50),
    @UserName NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;

    ---------------------------------------------------------
    -- Make playlists of OTHER users inactive
    ---------------------------------------------------------
    UPDATE dbo.TrueColorPlaylist
    SET
        IsActive = 0,
        UpdatedDate = GETDATE()
    WHERE IsDeleted = 0
      AND IsActive = 1
      AND ISNULL(UserId, '') <> @UserId;

    ---------------------------------------------------------
    -- Return number of playlists made inactive
    ---------------------------------------------------------
    SELECT @@ROWCOUNT AS Result;
END;