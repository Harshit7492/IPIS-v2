CREATE TABLE [dbo].[TRAINMASTER] (
    [TRAIN_NUMBER]        NVARCHAR (5)   NOT NULL,
    [TRAIN_NAME_ENGLISH]  NVARCHAR (50)  NULL,
    [TRAIN_NAME_HINDI]    NVARCHAR (50)  NULL,
    [TRAIN_NAME_REGIONAL] NVARCHAR (50)  NULL,
    [ORIGIN_CODE]         NVARCHAR (5)   NULL,
    [DESTINATION_CODE]    NVARCHAR (5)   NULL,
    [ARRIVAL_TIME]        NVARCHAR (5)   NULL,
    [DEPARTURE_TIME]      NVARCHAR (5)   NULL,
    [PLATFORM_NUMBER]     NVARCHAR (2)   NULL,
    [RUNNING_DAYS]        NVARCHAR (10)  NULL,
    [TRAIN_TYPE]          NVARCHAR (50)  NULL,
    [TRAIN_CATEOGARY]     NVARCHAR (20)  NULL,
    [VIA1_CODE]           NVARCHAR (5)   NULL,
    [VIA2_CODE]           NVARCHAR (5)   NULL,
    [VIA3_CODE]           NVARCHAR (5)   NULL,
    [VIA4_CODE]           NVARCHAR (5)   NULL,
    [STATUS]              NVARCHAR (1)   NULL,
    [PF_END]              NVARCHAR (5)   NULL,
    [REGIONAL_BITMAP]     NVARCHAR (MAX) NULL,
    [TRAIN_SORT_TIME]     NVARCHAR (255) NULL,
    [COACH_SEQUENCE]      NVARCHAR (500) NULL,
    [stnSrNo]             INT            NULL,
    [STD]                 DATETIME       NULL,
    [ADFlag]              NVARCHAR (10)  NULL,
    [ID]                  INT            IDENTITY (1, 1) NOT NULL,
    CONSTRAINT [PK_TRAINMASTER] PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO
ALTER TABLE [dbo].[TRAINMASTER] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_TRAINMASTER_Sync
ON dbo.TRAINMASTER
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
        'TRAINMASTER',
        CONVERT(NVARCHAR(450), I.ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.ID = I.ID
    WHERE D.ID IS NULL;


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
        'TRAINMASTER',
        CONVERT(NVARCHAR(450), I.ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.ID = I.ID;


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
        'TRAINMASTER',
        CONVERT(NVARCHAR(450), D.ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.ID = D.ID
    WHERE I.ID IS NULL;


    /* ================= REMOVE TOMBSTONE ================= */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'TRAINMASTER'
       AND T.PrimaryKeyValue = CONVERT(NVARCHAR(450), I.ID);


    /* ================= TOMBSTONE ================= */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.ID) AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.ID = D.ID
        WHERE I.ID IS NULL
    ) AS Source

    ON Target.TableName = 'TRAINMASTER'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'TRAINMASTER'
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
            'TRAINMASTER',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'TRAINMASTER'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;
GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[TRAIN_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'TRAIN_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[TRAIN_NAME_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[TRAIN_NAME_HINDI]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_HINDI';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[TRAIN_NAME_REGIONAL]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_REGIONAL';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[ORIGIN_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'ORIGIN_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[DESTINATION_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'DESTINATION_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[ARRIVAL_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'ARRIVAL_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[DEPARTURE_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'DEPARTURE_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[PLATFORM_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'PLATFORM_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[RUNNING_DAYS]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'RUNNING_DAYS';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[TRAIN_TYPE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'TRAIN_TYPE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[TRAIN_CATEOGARY]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'TRAIN_CATEOGARY';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[VIA1_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'VIA1_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[VIA2_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'VIA2_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[VIA3_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'VIA3_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[VIA4_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'VIA4_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[STATUS]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'STATUS';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[PF_END]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'PF_END';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[REGIONAL_BITMAP]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'REGIONAL_BITMAP';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINMASTER].[TRAIN_SORT_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINMASTER', @level2type = N'COLUMN', @level2name = N'TRAIN_SORT_TIME';

