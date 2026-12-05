CREATE PROC [dbo].[USP_GET_ADMIN_SETTINGS]
 @id int
 AS
 BEGIN
 SELECT * from AdminSetting order by Sr_No
 END


 select * from TRAINUPDATEDDATA;