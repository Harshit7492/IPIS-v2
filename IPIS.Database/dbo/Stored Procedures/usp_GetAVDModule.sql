
CREATE     PROCEDURE [dbo].[usp_GetAVDModule]
AS
BEGIN
    SET NOCOUNT ON;

    /* RESULT SET 1: Active VDB Boards */

    SELECT
        COUNT(*) OVER() AS TotalActiveAVDBoards,
        BS.BOARD_ID,
        BS.BOARD_IP,
        BS.BOARD_NAME
    FROM BoardSetting BS
    WHERE BS.BOARD_NAME = 'Advance Video Display Board'
      AND BS.IsActive = 1;


    /* RESULT SET 2: TrueColor Playlist Information */

    SELECT
        PL.ID AS PlaylistID,
        PL.PlaylistName,
        TC.ID AS ItemID,
        TC.AdvType,
        TC.FilePath,
		TC.PlayDuration
    FROM TrueColorPlaylist PL

    CROSS APPLY STRING_SPLIT(PL.ItemIDs, ',') Items

    INNER JOIN TrueColor TC
        ON TC.ID = TRY_CONVERT(INT, TRIM(Items.value))

    WHERE PL.PlaylistType = 'AVD'
      AND PL.IsActive = 1
      AND PL.IsDeleted = 0
      AND ISNULL(TC.IsDeleted, 0) = 0

      -- At least one VDB board must have made
      -- an API request in the last 30 seconds
      AND EXISTS
      (
          SELECT 1
          FROM BoardSetting BS
          INNER JOIN API_LIVE_DATA_LOG L
              ON L.DeviceIP = BS.BOARD_IP
          WHERE BS.BOARD_NAME = 'Advance Video Display Board'
            AND BS.IsActive = 1
            AND L.DeviceType = 'AVD'
            AND L.LogTime >= DATEADD(SECOND, -60, GETDATE())
      )

    ORDER BY TC.ID;

END;