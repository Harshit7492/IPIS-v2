CREATE TABLE [dbo].[SyncChange] (
    [ChangeId]        BIGINT         IDENTITY (1, 1) NOT NULL,
    [TableName]       [sysname]      NOT NULL,
    [PrimaryKeyValue] NVARCHAR (450) NOT NULL,
    [Operation]       CHAR (1)       NOT NULL,
    [ChangedAt]       DATETIME2 (7)  NOT NULL,
    [ChangedBy]       VARCHAR (20)   NOT NULL,
    CONSTRAINT [PK_SyncChange] PRIMARY KEY CLUSTERED ([ChangeId] ASC),
    CONSTRAINT [CK_SyncChange_Operation] CHECK ([Operation]='D' OR [Operation]='U' OR [Operation]='I')
);

