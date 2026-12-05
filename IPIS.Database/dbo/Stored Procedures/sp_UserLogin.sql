CREATE PROCEDURE dbo.sp_UserLogin
(
    @UserId INT,
    @UserAccessId INT,
    @UserName NVARCHAR(100)
)
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO dbo.UserLoginHistory
    (
        UserId,
        UserAccessId,
        UserName,
        LogInDateTime
    )
    VALUES
    (
        @UserId,
        @UserAccessId,
        @UserName,
        GETDATE()       -- Automatically stores current date & time
    );

    SELECT SCOPE_IDENTITY() AS LoginHistoryID;
END;