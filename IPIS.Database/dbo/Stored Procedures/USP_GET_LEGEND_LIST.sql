
 CREATE PROC [dbo].[USP_GET_LEGEND_LIST]
 @id int
 AS
 BEGIN 
 SELECT * FROM LegendList (NOLOCK) order by Legend_Code
 END