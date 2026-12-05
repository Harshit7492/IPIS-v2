CREATE TABLE [dbo].[SyncOrigin] (
    [TableName]         NVARCHAR (128) NOT NULL,
    [PKValue]           NVARCHAR (450) NOT NULL,
    [LastSyncedVersion] BIGINT         NOT NULL,
    [UpdatedAt]         DATETIME2 (7)  DEFAULT (sysutcdatetime()) NOT NULL,
    CONSTRAINT [PK_SyncOrigin] PRIMARY KEY CLUSTERED ([TableName] ASC, [PKValue] ASC)
);

