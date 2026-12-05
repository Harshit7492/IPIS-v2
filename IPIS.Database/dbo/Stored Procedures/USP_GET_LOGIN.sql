
CREATE PROC [dbo].[USP_GET_LOGIN]
    @userName NVARCHAR(225),
    @password NVARCHAR(225)
AS
BEGIN
    SET NOCOUNT ON;

    -- Login Successful
    -- Case-sensitive username and password comparison
    IF EXISTS
    (
        SELECT 1
        FROM LOGINUSER WITH (NOLOCK)
        WHERE user_Name COLLATE Latin1_General_CS_AS = @userName COLLATE Latin1_General_CS_AS
          AND [password] COLLATE Latin1_General_CS_AS = @password COLLATE Latin1_General_CS_AS
          AND IsActive = 1
    )
    BEGIN
        SELECT
            1 AS StatusCode,
            LoginId AS UserId
        FROM LOGINUSER WITH (NOLOCK)
        WHERE user_Name COLLATE Latin1_General_CS_AS = @userName COLLATE Latin1_General_CS_AS
          AND [password] COLLATE Latin1_General_CS_AS = @password COLLATE Latin1_General_CS_AS
          AND IsActive = 1;

        RETURN;
    END

    -- User Inactive
    -- Case-sensitive username and password comparison
    IF EXISTS
    (
        SELECT 1
        FROM LOGINUSER WITH (NOLOCK)
        WHERE user_Name COLLATE Latin1_General_CS_AS = @userName COLLATE Latin1_General_CS_AS
          AND [password] COLLATE Latin1_General_CS_AS = @password COLLATE Latin1_General_CS_AS
          AND IsActive = 0
    )
    BEGIN
        SELECT
            2 AS StatusCode,
            0 AS UserId;

        RETURN;
    END

    -- Invalid Username/Password
    SELECT
        0 AS StatusCode,
        0 AS UserId;
END