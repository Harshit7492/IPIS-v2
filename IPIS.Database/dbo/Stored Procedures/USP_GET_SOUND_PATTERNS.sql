
CREATE PROC USP_GET_SOUND_PATTERNS
    @traintype NVARCHAR(225),
    @trainstatus NVARCHAR(225),
    @columnName NVARCHAR(225)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @sql NVARCHAR(MAX);

    SET @sql = '
        SELECT ' + QUOTENAME(@columnName) + ' AS Pattern
        FROM TRAINANNOUNCEPATTERN
        WHERE TRAIN_TYPE = @traintype
        AND TRAIN_STATUS_ENGLISH = @trainstatus
    ';

    EXEC sp_executesql
        @sql,
        N'@traintype NVARCHAR(225), @trainstatus NVARCHAR(225)',
        @traintype = @traintype,
        @trainstatus = @trainstatus;
END