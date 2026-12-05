 CREATE PROCEDURE [dbo].[USP_SAVE_TRAIN_MASKING]
        @TrainNumber NVARCHAR(20),
        @TrainName NVARCHAR(200) = NULL,
        @Remarks NVARCHAR(500) = NULL
    AS
    BEGIN
        INSERT INTO dbo.TRAIN_MASK (TRAIN_NO, TRAIN_NAME, MASKED_DATE, REMARKS)
        VALUES (@TrainNumber, @TrainName, GETDATE(), @Remarks)
    END