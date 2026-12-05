CREATE TABLE [dbo].[LOGLED_SHORT_OPEN] (
    [ID]         INT           IDENTITY (1, 1) NOT NULL,
    [Board_ID]   INT           NULL,
    [Board_IP]   VARCHAR (50)  NULL,
    [Board_Name] VARCHAR (100) NULL,
    [PF_Number]  VARCHAR (50)  NULL,
    [ledMatrix]  VARCHAR (MAX) NULL,
    [logDate]    DATETIME      DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([ID] ASC)
);

