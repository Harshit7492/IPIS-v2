CREATE   PROCEDURE USP_CHECK_TRUE_COLOR_IDENTITY  
AS  
BEGIN  
    SET NOCOUNT ON;  
  
    SELECT COLUMNPROPERTY(  
        OBJECT_ID('TrueColor'),  
        'ID',  
        'IsIdentity'  
    );  
END;