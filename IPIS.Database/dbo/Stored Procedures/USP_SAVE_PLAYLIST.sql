
CREATE PROCEDURE [dbo].[USP_SAVE_PLAYLIST]
(
    @ID INT = 0,
    @PlaylistName NVARCHAR(100),
    @PlaylistType NVARCHAR(50) = NULL,
    @IsActive BIT = 0,
    @Repeat INT = 1,
    @StartDateTime DATETIME = NULL,
    @EndDateTime DATETIME = NULL,
    @ItemIDs NVARCHAR(MAX) = NULL,
	@FlagRepeat INT = 0,

    -- Logged-in user
    @UserId NVARCHAR(50),
    @UserName NVARCHAR(255),
	@TVLineCount NVARCHAR(10)
)
AS
BEGIN
    SET NOCOUNT ON;

    ------------------------------------------------------------
    -- Duplicate name check for CURRENT USER only
    ------------------------------------------------------------
    IF EXISTS
    (
        SELECT 1
        FROM dbo.TrueColorPlaylist
        WHERE PlaylistName = @PlaylistName
          AND UserId = @UserId
          AND IsDeleted = 0
          AND ID <> @ID
    )
    BEGIN
        SELECT -1 AS Result;
        RETURN;
    END


    ------------------------------------------------------------
    -- Validate dates
    ------------------------------------------------------------
    IF @StartDateTime IS NOT NULL
       AND @EndDateTime IS NOT NULL
    BEGIN
        IF @StartDateTime >= @EndDateTime
        BEGIN
            SELECT -2 AS Result;
            RETURN;
        END
    END


    ------------------------------------------------------------
    -- INSERT
    ------------------------------------------------------------
    IF @ID = 0
    BEGIN
        INSERT INTO dbo.TrueColorPlaylist
        (
            PlaylistName,
            PlaylistType,
            IsActive,
            [Repeat],
            StartDateTime,
            EndDateTime,
            ItemIDs,
            CreatedDate,
            IsDeleted,
            UserId,
            UserName,
			TVLineCount,
			FLagRepeat
        )
        VALUES
        (
            @PlaylistName,
            @PlaylistType,
            @IsActive,
            @Repeat,
            @StartDateTime,
            @EndDateTime,
            @ItemIDs,
            GETDATE(),
            0,
            @UserId,
            @UserName,
			@TVLineCount,
			@FlagRepeat
        );

        SET @ID = SCOPE_IDENTITY();
    END

    ------------------------------------------------------------
    -- UPDATE
    ------------------------------------------------------------
    ELSE
    BEGIN
        UPDATE dbo.TrueColorPlaylist
        SET
            PlaylistName = @PlaylistName,
            PlaylistType = @PlaylistType,
            IsActive = @IsActive,
            [Repeat] = @Repeat,
            StartDateTime = @StartDateTime,
            EndDateTime = @EndDateTime,
			TVLineCount = @TVLineCount,
			FlagRepeat = @FlagRepeat,

            ItemIDs =
                CASE
                    WHEN @ItemIDs IS NOT NULL
                    THEN @ItemIDs
                    ELSE ItemIDs
                END,

            UserId = @UserId,
            UserName = @UserName,
            UpdatedDate = GETDATE()

        WHERE ID = @ID
          AND UserId = @UserId
          AND IsDeleted = 0;
    END


    ------------------------------------------------------------
    -- Keep only ONE active playlist per PlaylistType
    -- FOR THE CURRENT USER
    ------------------------------------------------------------
    IF @IsActive = 1
    BEGIN
        UPDATE dbo.TrueColorPlaylist
        SET
            IsActive = 0,
            UpdatedDate = GETDATE()

        WHERE ID <> @ID
          AND UserId = @UserId
          AND
          (
              (
                  @PlaylistType IS NOT NULL
                  AND PlaylistType = @PlaylistType
              )
              OR
              (
                  @PlaylistType IS NULL
                  AND PlaylistType IS NULL
              )
          )
          AND IsDeleted = 0;
    END


    ------------------------------------------------------------
    -- Return saved playlist ID
    ------------------------------------------------------------
    SELECT @ID AS Result;
END;