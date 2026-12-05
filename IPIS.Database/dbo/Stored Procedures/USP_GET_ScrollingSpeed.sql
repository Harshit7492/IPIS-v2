
CREATE PROC USP_GET_ScrollingSpeed
@speedid int
AS
BEGIN
if @speedid=0
	SELECT * FROM ScrollingSpeed(NOLOCK);
else
	SELECT * FROM ScrollingSpeed(NOLOCK) WHERE ID=@speedid
END