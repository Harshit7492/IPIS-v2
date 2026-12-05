

-- 2. USP_SET_ACTIVE_PLAYLIST
-- Activates the specified playlist and deactivates other playlists of the SAME PlaylistType only.
CREATE   PROCEDURE [dbo].[USP_SET_ACTIVE_PLAYLIST]
(
    @PlaylistID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        DECLARE @PlaylistType NVARCHAR(50);

        SELECT @PlaylistType = PlaylistType
        FROM TrueColorPlaylist
        WHERE ID = @PlaylistID
          AND IsDeleted = 0;

        -- Deactivate only other playlists of the same type (OVD vs TV)
        UPDATE TrueColorPlaylist
        SET IsActive = 0,
            UpdatedDate = GETDATE()
        WHERE ID <> @PlaylistID
          AND (
                (@PlaylistType IS NOT NULL AND PlaylistType = @PlaylistType)
                OR (@PlaylistType IS NULL AND PlaylistType IS NULL)
              )
          AND IsDeleted = 0;

        -- Activate selected playlist
        UPDATE TrueColorPlaylist
        SET IsActive = 1,
            UpdatedDate = GETDATE()
        WHERE ID = @PlaylistID
          AND IsDeleted = 0;

        COMMIT TRANSACTION;

        SELECT 1 AS Result;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        SELECT 0 AS Result;
    END CATCH
END;