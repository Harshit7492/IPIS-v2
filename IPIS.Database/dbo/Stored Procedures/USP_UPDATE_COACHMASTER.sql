CREATE PROC [dbo].[USP_UPDATE_COACHMASTER]
(
    @SR_NO INT,
    @LEGEND_CODE NVARCHAR(225),
    @LEGEND NVARCHAR(225),
    @LEGEND_HINDI NVARCHAR(225)
)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @Result INT;

    -- Normalize blanks/whitespace to NULL so empty values never "match" each other
    SET @LEGEND = NULLIF(LTRIM(RTRIM(@LEGEND)), '');
    SET @LEGEND_HINDI = NULLIF(LTRIM(RTRIM(@LEGEND_HINDI)), '');
    SET @LEGEND_CODE = LTRIM(RTRIM(@LEGEND_CODE));

    BEGIN TRY
        -- Check duplicate English Legend (only if a value was actually provided)
        IF @LEGEND IS NOT NULL
           AND EXISTS
           (
               SELECT 1
               FROM LEGENDLIST
               WHERE LEGEND = @LEGEND
                 AND SR_NO <> @SR_NO
           )
        BEGIN
            SET @Result = 0; -- Duplicate English Legend
        END
        -- Check duplicate Hindi Legend (only if a value was actually provided)
        ELSE IF @LEGEND_HINDI IS NOT NULL
             AND EXISTS
             (
                 SELECT 1
                 FROM LEGENDLIST
                 WHERE LEGEND_HINDI = @LEGEND_HINDI
                   AND SR_NO <> @SR_NO
             )
        BEGIN
            SET @Result = 0; -- Duplicate Hindi Legend
        END
        ELSE
        BEGIN
            IF @SR_NO = 0
            BEGIN
                INSERT INTO LEGENDLIST (LEGEND_CODE, LEGEND, LEGEND_HINDI)
                VALUES (@LEGEND_CODE, @LEGEND, @LEGEND_HINDI);
            END
            ELSE
            BEGIN
                UPDATE LEGENDLIST
                SET LEGEND_CODE = @LEGEND_CODE,
                    LEGEND = @LEGEND,
                    LEGEND_HINDI = @LEGEND_HINDI
                WHERE SR_NO = @SR_NO;
            END
            SET @Result = 1; -- Success
        END
    END TRY
    BEGIN CATCH
        SET @Result = 0; -- SQL error
    END CATCH

    SELECT @Result AS Result;
END