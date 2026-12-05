
CREATE PROCEDURE [dbo].[USP_GET_TRUE_COLOR_DATA]
    @UserId NVARCHAR(50)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT *
    FROM dbo.TrueColor
    WHERE IsDeleted = 0
      AND UserId = @UserId
      AND
      (
          (
              AdvType = 'Train Info'
              AND ID =
              (
                  SELECT MAX(ID)
                  FROM dbo.TrueColor
                  WHERE AdvType = 'Train Info'
                    AND IsDeleted = 0
                    AND UserId = @UserId
              )
          )
          OR AdvType <> 'Train Info'
      )
    ORDER BY ID ASC;
END;