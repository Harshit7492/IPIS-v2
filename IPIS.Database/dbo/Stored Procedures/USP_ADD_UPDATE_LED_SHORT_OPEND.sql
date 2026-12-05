
CREATE PROCEDURE USP_ADD_UPDATE_LED_SHORT_OPEND
@ID integer,
@Board_ID int,
@Board_IP nvarchar(225),
@Board_Name nvarchar(225),
@PF_Number int,
@RowNumber int,
@ColumnNumber int,
@Description nvarchar(500)
AS
BEGIN
IF @ID=0
INSERT INTO LED_SHORT_OPEN VALUES(@Board_ID,@Board_IP,@PF_Number,@Board_Name,@RowNumber,@ColumnNumber,@Description,Getdate())
ELSE
UPDATE LED_SHORT_OPEN SET RowNumber=@RowNumber,ColumnNumber=@ColumnNumber,Description=@Description
WHERE Board_ID=@Board_ID
END