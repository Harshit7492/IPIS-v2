CREATE PROC USP_GET_FontSize
@sizeid int
AS
BEGIN
if @sizeid=0
	SELECT * FROM FontSize(NOLOCK);
else
	SELECT * FROM FontSize(NOLOCK) WHERE SIZE_ID=@sizeid
END