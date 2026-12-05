CREATE PROCEDURE USP_DELETE_TRUE_COLOR
    @ID INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE TrueColor
    SET IsDeleted = 1
    WHERE ID = @ID;

    DECLARE @Result INT = @@ROWCOUNT;

    UPDATE TrueColorPlaylist
    SET ItemIDs =
    (
        SELECT STRING_AGG(value, ',')
        FROM STRING_SPLIT(ItemIDs, ',')
        WHERE TRY_CAST(value AS INT) <> @ID
    )
    WHERE ItemIDs IS NOT NULL
      AND ',' + ItemIDs + ',' LIKE '%,' + CAST(@ID AS VARCHAR(20)) + ',%';

    SELECT @Result;
END