
 CREATE FUNCTION [dbo].[SplitString] (@String NVARCHAR(MAX), @Delimiter CHAR(1))
RETURNS @Result TABLE (Value INT)
AS
BEGIN
    DECLARE @Index INT
    DECLARE @Value NVARCHAR(255)

    WHILE LEN(@String) > 0
    BEGIN
        SET @Index = CHARINDEX(@Delimiter, @String)
        IF @Index = 0
        BEGIN
            SET @Value = @String
            SET @String = ''
        END
        ELSE
        BEGIN
            SET @Value = LEFT(@String, @Index - 1)
            SET @String = RIGHT(@String, LEN(@String) - @Index)
        END

        INSERT INTO @Result (Value)
        SELECT CAST(@Value AS INT)
    END

    RETURN
END