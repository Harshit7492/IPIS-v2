CREATE TABLE [dbo].[CAP] (
    [Id]            INT            IDENTITY (1, 1) NOT NULL,
    [Identifier]    NVARCHAR (100) NOT NULL,
    [AlarmType]     NVARCHAR (50)  NOT NULL,
    [Message]       NVARCHAR (MAX) NULL,
    [Audio_Path]    NVARCHAR (255) NULL,
    [StartDateTime] DATETIME       NULL,
    [EndDateTime]   DATETIME       NULL,
    [EvenStatus]    INT            DEFAULT ((0)) NOT NULL,
    [PauseTime]     DATETIME       NULL,
    [Displaycount]  INT            DEFAULT ((0)) NOT NULL,
    [AnnounceCount] INT            DEFAULT ((0)) NOT NULL,
    [Validatetime]  DATETIME       NULL,
    [CreatedAt]     DATETIME       DEFAULT (getdate()) NOT NULL,
    PRIMARY KEY CLUSTERED ([Id] ASC)
);

