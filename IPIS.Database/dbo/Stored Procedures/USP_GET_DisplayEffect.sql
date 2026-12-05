CREATE PROC USP_GET_DisplayEffect
@effectid int
AS
BEGIN
if @effectid=0
	SELECT * FROM DisplayEffect(NOLOCK);
else
	SELECT * FROM DisplayEffect(NOLOCK) WHERE EFFECT_ID=@effectid
END