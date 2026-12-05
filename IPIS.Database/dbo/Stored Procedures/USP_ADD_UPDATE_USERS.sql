
CREATE PROCEDURE USP_ADD_UPDATE_USERS
(
    @Loginid INT = 0,
    @user_Name NVARCHAR(225) = NULL,
    @password NVARCHAR(225) = NULL,
    @ACCESS_ID INT = NULL,
    @IsActive INT = 1
)
AS
BEGIN
    SET NOCOUNT ON; 
    DECLARE @errorMsg INT = 0;

    BEGIN TRY
        IF @Loginid = 0
        BEGIN
            INSERT INTO LOGINUSER(user_Name, password, ACCESS_ID, IsActive) 
            VALUES(@user_Name, @password, @ACCESS_ID, @IsActive);

            SET @errorMsg = 1;  
        END
        ELSE
        BEGIN
            UPDATE LOGINUSER 
            SET user_Name = @user_Name,
                password = @password,
                ACCESS_ID = @ACCESS_ID,
                IsActive = @IsActive
            WHERE Loginid = @Loginid;

            SET @errorMsg = 1;  
        END
    END TRY
    BEGIN CATCH
        SET @errorMsg = 0;  
    END CATCH

    SELECT @errorMsg AS Msg;
END