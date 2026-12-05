CREATE   PROCEDURE USP_CHECK_TRAIN_INFO_EXISTS  
    @ID INT = -1  
AS  
BEGIN  
    SET NOCOUNT ON;  
  
    SELECT COUNT(*)  
    FROM TrueColor  
    WHERE AdvType = 'Train Info'  
      AND IsDeleted = 0  
      AND (@ID = -1 OR ID <> @ID);  
END;