CREATE TABLE [dbo].[SyncState] (
    [PeerNodeId]   VARCHAR (20)  NOT NULL,
    [LastChangeId] BIGINT        CONSTRAINT [DF_SyncState_LastChangeId] DEFAULT ((0)) NOT NULL,
    [UpdatedAt]    DATETIME2 (7) CONSTRAINT [DF_SyncState_UpdatedAt] DEFAULT (sysutcdatetime()) NOT NULL,
    CONSTRAINT [PK_SyncState] PRIMARY KEY CLUSTERED ([PeerNodeId] ASC)
);

