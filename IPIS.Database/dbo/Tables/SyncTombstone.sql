CREATE TABLE [dbo].[SyncTombstone] (
    [TableName]       VARCHAR (128)  NOT NULL,
    [PrimaryKeyValue] NVARCHAR (255) NOT NULL,
    [ChangedAt]       DATETIME2 (7)  NOT NULL,
    [ChangedBy]       VARCHAR (20)   NOT NULL,
    [ChangeId]        BIGINT         NOT NULL,
    CONSTRAINT [PK_SyncTombstone] PRIMARY KEY CLUSTERED ([TableName] ASC, [PrimaryKeyValue] ASC)
);

