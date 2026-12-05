CREATE PROCEDURE sp_UserLogout
(
    @UserId INT
)
AS
BEGIN
    UPDATE UserLoginHistory
    SET LogOutDateTime = GETDATE()
    WHERE UserId = @UserId
      AND LogOutDateTime IS NULL;
END