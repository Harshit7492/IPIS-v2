CREATE PROCEDURE USP_GET_ACTIVE_TRUECOLOR_MEDIA
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        T.ID,
        T.AdvType,
        T.FilePath,
        T.FileName,
        T.MessageName,
        T.MessageEffect,
        T.MessageDetails,
        T.StartDateTime,
        T.EndDateTime,
        T.PlayDuration,
        T.DisplayOrder,
        T.PlayTimes,
        T.PlayUnlimited,
        T.RepeatMinutes,
        T.MessageFont,
        T.MessageColor,
        T.EffectSpeed,
        T.PlaylistID
    FROM dbo.TrueColor T
    INNER JOIN dbo.TrueColorPlaylist P
        ON T.PlaylistID = P.ID
    WHERE
        P.IsActive = 1
        AND T.IsDeleted = 0
        AND P.IsDeleted = 0
    ORDER BY T.DisplayOrder;
END