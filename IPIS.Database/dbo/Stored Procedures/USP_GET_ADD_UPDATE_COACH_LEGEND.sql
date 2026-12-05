CREATE PROCEDURE [dbo].[USP_GET_ADD_UPDATE_COACH_LEGEND]
(
    @SR_NO SMALLINT = 0,
    @LEGEND_CODE NVARCHAR(50) = NULL,
    @LEGEND NVARCHAR(100) = NULL,
    @LEGEND_HINDI NVARCHAR(100) = NULL
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @errorMsg INT = 0;

    BEGIN TRY

        -- Check duplicate English or Hindi legend
        IF EXISTS
        (
            SELECT 1
            FROM LEGENDLIST
            WHERE
                (LEGEND = @LEGEND OR LEGEND_HINDI = @LEGEND_HINDI)
                AND SR_NO <> @SR_NO
        )
        BEGIN
            SET @errorMsg = 2;   -- Duplicate found
        END
        ELSE
        BEGIN
            IF @SR_NO = 0
            BEGIN
                INSERT INTO LEGENDLIST
                (
                    LEGEND_CODE,
                    LEGEND,
                    LEGEND_HINDI
                )
                VALUES
                (
                    @LEGEND_CODE,
                    @LEGEND,
                    @LEGEND_HINDI
                );
            END
            ELSE
            BEGIN
                UPDATE LEGENDLIST
                SET
                    LEGEND_CODE = @LEGEND_CODE,
                    LEGEND = @LEGEND,
                    LEGEND_HINDI = @LEGEND_HINDI
                WHERE SR_NO = @SR_NO;
            END

            SET @errorMsg = 1; -- Success
        END

    END TRY
    BEGIN CATCH
        SET @errorMsg = 0; -- SQL Error
    END CATCH

    SELECT @errorMsg AS Msg;
END