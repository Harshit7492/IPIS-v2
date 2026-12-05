CREATE TABLE [dbo].[TrainType] (
    [ID]          INT           IDENTITY (1, 1) NOT NULL,
    [TrainType]   NVARCHAR (50) NOT NULL,
    [IsActive]    BIT           DEFAULT ((1)) NOT NULL,
    [CreatedDate] DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([ID] ASC)
);

