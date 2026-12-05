CREATE PROC USP_GET_letterGap
@letterid int
AS
BEGIN
if @letterid=0
	SELECT * FROM LetterGap(NOLOCK);
else
	SELECT * FROM LetterGap(NOLOCK) WHERE GAP_ID=@letterid
END