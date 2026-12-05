CREATE PROCEDURE [dbo].[USP_MANAGE_PLAYLIST_ITEM]
(
    @Action NVARCHAR(10),      -- ADD / REMOVE
    @PlaylistID INT,
    @TrueColorID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @ItemIDs NVARCHAR(MAX);
    DECLARE @ItemID NVARCHAR(20);

    SET @ItemID = CAST(@TrueColorID AS NVARCHAR(20));

    SELECT @ItemIDs = ISNULL(ItemIDs, '')
    FROM TrueColorPlaylist
    WHERE ID = @PlaylistID
      AND IsDeleted = 0;

    IF @Action = 'ADD'
    BEGIN
        -- Prevent duplicate IDs
        IF ',' + @ItemIDs + ',' NOT LIKE '%,' + @ItemID + ',%'
        BEGIN
            IF @ItemIDs = ''
                SET @ItemIDs = @ItemID;
            ELSE
                SET @ItemIDs = @ItemIDs + ',' + @ItemID;

            UPDATE TrueColorPlaylist
            SET ItemIDs = @ItemIDs,
                UpdatedDate = GETDATE()
            WHERE ID = @PlaylistID
              AND IsDeleted = 0;
        END

        SELECT 1 AS Result;
        RETURN;
    END

    IF @Action = 'REMOVE'
    BEGIN
        SET @ItemIDs = ',' + @ItemIDs + ',';

        SET @ItemIDs = REPLACE(@ItemIDs, ',' + @ItemID + ',', ',');

        -- Remove leading/trailing commas
        WHILE LEFT(@ItemIDs, 1) = ','
            SET @ItemIDs = STUFF(@ItemIDs, 1, 1, '');

        WHILE RIGHT(@ItemIDs, 1) = ','
            SET @ItemIDs = LEFT(@ItemIDs, LEN(@ItemIDs) - 1);

        UPDATE TrueColorPlaylist
        SET ItemIDs = @ItemIDs,
            UpdatedDate = GETDATE()
        WHERE ID = @PlaylistID
          AND IsDeleted = 0;

        SELECT 1 AS Result;
        RETURN;
    END

    SELECT 0 AS Result;
END