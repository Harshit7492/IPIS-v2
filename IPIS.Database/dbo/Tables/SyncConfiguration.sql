CREATE TABLE [dbo].[SyncConfiguration] (
    [ConfigId]    TINYINT       NOT NULL,
    [LocalNodeId] VARCHAR (20)  NOT NULL,
    [NodeName]    VARCHAR (50)  NOT NULL,
    [UpdatedAt]   DATETIME2 (7) CONSTRAINT [DF_SyncConfiguration_UpdatedAt] DEFAULT (sysutcdatetime()) NOT NULL,
    CONSTRAINT [PK_SyncConfiguration] PRIMARY KEY CLUSTERED ([ConfigId] ASC),
    CONSTRAINT [CK_SyncConfiguration_ConfigId] CHECK ([ConfigId]=(1))
);

