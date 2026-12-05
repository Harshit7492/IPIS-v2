CREATE TABLE [dbo].[LOGDISPLAYBOARD] (
    [Id]                   INT            IDENTITY (1, 1) NOT NULL,
    [LOG_DATE]             DATETIME2 (0)  NOT NULL,
    [USER_NAME]            NVARCHAR (25)  NULL,
    [USER_TYPE]            NVARCHAR (20)  NULL,
    [TRAIN_NUMBER]         NVARCHAR (5)   NULL,
    [TRAIN_NAME_ENGLISH]   NVARCHAR (50)  NULL,
    [ARRIVAL_TIME]         DATETIME2 (0)  NULL,
    [DEPARTURE_TIME]       DATETIME2 (0)  NULL,
    [TRAIN_STATUS_ENGLISH] NVARCHAR (50)  NULL,
    [PLATFORM_NUMBER]      NVARCHAR (2)   NULL,
    [BOARD_NAME]           NVARCHAR (50)  NULL,
    [DATA_STATUS]          NVARCHAR (100) NULL,
    [COACH_SEQUENCE]       NVARCHAR (255) NULL,
    [TRAIN_DATE]           NVARCHAR (50)  NULL,
    [VENDOR_NAME]          NVARCHAR (100) NULL,
    CONSTRAINT [PK_LOGDISPLAYBOARD] PRIMARY KEY CLUSTERED ([Id] ASC)
);


GO
ALTER TABLE [dbo].[LOGDISPLAYBOARD] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_LOGDISPLAYBOARD_Sync
ON dbo.LOGDISPLAYBOARD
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
        'LOGDISPLAYBOARD',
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
        'LOGDISPLAYBOARD',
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
        'LOGDISPLAYBOARD',
        CONVERT(NVARCHAR(450), D.Id),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.Id = D.Id
    WHERE I.Id IS NULL;


    /* ================= REMOVE TOMBSTONE ================= */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'LOGDISPLAYBOARD'
       AND T.PrimaryKeyValue = CONVERT(NVARCHAR(450), I.Id);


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

    ON Target.TableName = 'LOGDISPLAYBOARD'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LOGDISPLAYBOARD'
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
            'LOGDISPLAYBOARD',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LOGDISPLAYBOARD'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;
GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[LOG_DATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'LOG_DATE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[USER_NAME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'USER_NAME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[USER_TYPE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'USER_TYPE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[TRAIN_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'TRAIN_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[TRAIN_NAME_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[ARRIVAL_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'ARRIVAL_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[DEPARTURE_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'DEPARTURE_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[TRAIN_STATUS_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'TRAIN_STATUS_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[PLATFORM_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'PLATFORM_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[BOARD_NAME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'BOARD_NAME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[DATA_STATUS]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'DATA_STATUS';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[COACH_SEQUENCE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'COACH_SEQUENCE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGDISPLAYBOARD].[TRAIN_DATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGDISPLAYBOARD', @level2type = N'COLUMN', @level2name = N'TRAIN_DATE';

