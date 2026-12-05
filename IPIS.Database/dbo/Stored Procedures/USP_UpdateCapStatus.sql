
CREATE PROCEDURE USP_UpdateCapStatus
AS
BEGIN
    SET NOCOUNT ON;

    -- Reset paused alerts back to active
    UPDATE CAP
    SET EvenStatus = 0
    WHERE PauseTime IS NOT NULL
      AND PauseTime > GETDATE()
      AND EvenStatus = 1;

    -- Expire old alerts
    UPDATE CAP
    SET EvenStatus = 3
    WHERE EndDateTime IS NOT NULL
      AND EndDateTime < GETDATE()
      AND EvenStatus IN (0, 1);
END