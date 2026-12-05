
CREATE PROC USP_GET_VideoType
@videoid int
AS
BEGIN
if @videoid=0
	SELECT * FROM VideoType(NOLOCK);
else
	SELECT * FROM VideoType(NOLOCK) WHERE ID=@videoid
END