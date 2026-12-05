
CREATE PROC [dbo].[USP_DELETE_BOARD]
    @IsHub INT,
    @ID INT
AS
BEGIN
    SET NOCOUNT ON;

    IF @IsHub = 0
    BEGIN
        -- @ID = BOARDSETTING.BOARD_ID
        DELETE FROM BOARDSETTING
        WHERE BOARD_ID = @ID;
    END
    ELSE
    BEGIN
        DECLARE @HubId INT;

        -- @ID = HUBCONFIG.ID
        -- Get the actual HUB_ID
        SELECT @HubId = HUB_ID
        FROM HUBCONFIG
        WHERE ID = @ID;

        -- Delete all boards belonging to this Hub
        DELETE FROM BOARDSETTING
        WHERE HUB_ID = @HubId;

        -- Delete Hub
        DELETE FROM HUBCONFIG
        WHERE ID = @ID;
    END
END