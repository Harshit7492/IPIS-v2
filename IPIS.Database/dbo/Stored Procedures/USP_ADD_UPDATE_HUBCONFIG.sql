
CREATE PROCEDURE [dbo].[USP_ADD_UPDATE_HUBCONFIG]
    @ID INT,
    @HUB_ID INT,
    @IsHub INT,
    @NODE_NAME NVARCHAR(225),
    @PF_ID INT,
    @HUB_IP NVARCHAR(100),
    @STATUS INT
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @msgInfo NVARCHAR(225);
    DECLARE @HubIPDownLink NVARCHAR(100);

    -- Automatically generate DownLink IP for HUB
    IF @IsHub > 0
    BEGIN
        DECLARE @LastOctet INT;

        SET @LastOctet = TRY_CAST(PARSENAME(@HUB_IP, 1) AS INT);

        IF @LastOctet IS NOT NULL
        BEGIN
            SET @HubIPDownLink = 
                CONCAT('10.0.', @LastOctet - 1, '.1');
        END

        -- ADD HUB
        IF @ID = 0
        BEGIN
            IF NOT EXISTS
            (
                SELECT 1
                FROM HUBCONFIG
                WHERE HUB_IP = @HUB_IP
            )
            BEGIN
                INSERT INTO HUBCONFIG
                (
                    HUB_ID,
                    NODE_NAME,
                    PF_ID,
                    HUB_IP,
                    HubIPDownLink,
                    STATUS,
                    Health_Status
                )
                VALUES
                (
                    @HUB_ID,
                    @NODE_NAME,
                    @PF_ID,
                    @HUB_IP,
                    @HubIPDownLink,
                    @STATUS,
                    0
                );

                SET @msgInfo = 'Added Successfully!!';
            END
            ELSE
            BEGIN
                SET @msgInfo = 'Provided IP Already Exists!!';
            END
        END
        ELSE
        BEGIN
            -- UPDATE HUB
            UPDATE HUBCONFIG
            SET
                PF_ID = @PF_ID,
                HUB_IP = @HUB_IP,
                HubIPDownLink = @HubIPDownLink,
                STATUS = @STATUS,
                NODE_NAME = @NODE_NAME,
                HUB_ID = @HUB_ID
            WHERE ID = @ID;

            IF @@ROWCOUNT > 0
                SET @msgInfo = 'Updated Successfully!!';
            ELSE
                SET @msgInfo = 'No HUB configuration found!!';
        END
    END
    ELSE
    BEGIN
        -- UPDATE BOARD (existing logic)
        UPDATE BOARDSETTING
        SET
            PF_NO = @PF_ID,
            BOARD_IP = @HUB_IP,
            IsActive = @STATUS
        WHERE BOARD_ID = @ID;

        IF @@ROWCOUNT > 0
            SET @msgInfo = 'Updated Successfully!!';
        ELSE
            SET @msgInfo = 'No Board configuration found!!';
    END

    SELECT @msgInfo AS Message;
END