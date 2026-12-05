CREATE TABLE [dbo].[LOGANNOUNCE] (
    [Id]                   INT           IDENTITY (1, 1) NOT NULL,
    [LOG_DATE]             DATETIME2 (0) NULL,
    [USER_NAME]            NVARCHAR (25) NULL,
    [USER_TYPE]            NVARCHAR (20) NULL,
    [TRAIN_NUMBER]         NVARCHAR (5)  NULL,
    [TRAIN_NAME_ENGLISH]   NVARCHAR (50) NULL,
    [ARRIVAL_TIME]         DATETIME2 (0) NULL,
    [DEPARTURE_TIME]       DATETIME2 (0) NULL,
    [TRAIN_STATUS_ENGLISH] NVARCHAR (50) NULL,
    [PLATFORM_NUMBER]      NVARCHAR (2)  NULL,
    [TRAIN_DATE]           NVARCHAR (50) NULL,
    CONSTRAINT [PK_LOGANNOUNCE] PRIMARY KEY CLUSTERED ([Id] ASC)
);


GO
ALTER TABLE [dbo].[LOGANNOUNCE] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_LOGANNOUNCE_Sync
ON dbo.LOGANNOUNCE
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF TRY_CAST(SESSION_CONTEXT(N'SyncApply') AS BIT) = 1
    BEGIN
        RETURN;
    END;

    DECLARE @NodeId VARCHAR(20);

    SELECT @NodeId = LocalNodeId
    FROM dbo.SyncConfiguration
    WHERE ConfigId = 1;

    DECLARE @ChangedAt DATETIME2(7);
    SET @ChangedAt = SYSUTCDATETIME();


    /* ================= INSERT ================= */

    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'LOGANNOUNCE',
        CONVERT(NVARCHAR(450), I.Id),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.Id = I.Id
    WHERE D.Id IS NULL;


    /* ================= UPDATE ================= */

    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'LOGANNOUNCE',
        CONVERT(NVARCHAR(450), I.Id),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.Id = I.Id;


    /* ================= DELETE ================= */

    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'LOGANNOUNCE',
        CONVERT(NVARCHAR(450), D.Id),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.Id = D.Id
    WHERE I.Id IS NULL;


    /* ============= REMOVE OLD TOMBSTONE ============= */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'LOGANNOUNCE'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.Id);


    /* ================= TOMBSTONE ================= */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.Id) AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.Id = D.Id
        WHERE I.Id IS NULL
    ) AS Source

    ON Target.TableName = 'LOGANNOUNCE'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LOGANNOUNCE'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )

    WHEN NOT MATCHED THEN
        INSERT
        (
            TableName,
            PrimaryKeyValue,
            ChangedAt,
            ChangedBy,
            ChangeId
        )
        VALUES
        (
            'LOGANNOUNCE',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LOGANNOUNCE'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;
GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[LOG_DATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'LOG_DATE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[USER_NAME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'USER_NAME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[USER_TYPE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'USER_TYPE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[TRAIN_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'TRAIN_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[TRAIN_NAME_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[ARRIVAL_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'ARRIVAL_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[DEPARTURE_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'DEPARTURE_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[TRAIN_STATUS_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'TRAIN_STATUS_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[PLATFORM_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'PLATFORM_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGANNOUNCE].[TRAIN_DATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGANNOUNCE', @level2type = N'COLUMN', @level2name = N'TRAIN_DATE';

