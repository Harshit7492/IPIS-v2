CREATE PROCEDURE [dbo].[USP_GET_TRAIN_STATUS_COLOUR]  
AS  
BEGIN  
    SET NOCOUNT ON;  
  
    SELECT  
       ID, STATUS_ENGLISH AS TrainStatus,  
       StatusColour AS StatusColour,
	   STATUS_CODE AS ArrivalDeparture
    FROM TRAINSTATUS  
    WHERE STATUS = 1 order by   STATUS_ENGLISH 
END