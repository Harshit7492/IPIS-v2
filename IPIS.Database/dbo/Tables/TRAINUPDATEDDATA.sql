CREATE TABLE [dbo].[TRAINUPDATEDDATA] (
    [TRAIN_NUMBER]               NVARCHAR (5)   NOT NULL,
    [TRAIN_NAME_ENGLISH]         NVARCHAR (50)  NULL,
    [TRAIN_NAME_HINDI]           NVARCHAR (50)  NULL,
    [TRAIN_NAME_REGIONAL]        NVARCHAR (50)  NULL,
    [SCHEDULE_ARRIVAL_TIME]      DATETIME2 (0)  NULL,
    [ACTUAL_ARRIVAL_TIME]        DATETIME2 (0)  NULL,
    [SCHEDULE_DEPARTURE_TIME]    DATETIME2 (0)  NULL,
    [ACTUAL_DEPARTURE_TIME]      DATETIME2 (0)  NULL,
    [SCHEDULE_PLATFORM_NUMBER]   NVARCHAR (2)   NULL,
    [ACTUAL_PLATFORM_NUMBER]     NVARCHAR (10)  NULL,
    [LATE]                       NVARCHAR (5)   NULL,
    [TRAIN_TYPE]                 NVARCHAR (5)   NULL,
    [TRAIN_STATUS_CODE]          NVARCHAR (1)   NULL,
    [TRAIN_STATUS_ENGLISH]       NVARCHAR (50)  NULL,
    [TRAIN_DATE]                 NVARCHAR (20)  NULL,
    [COACH_SEQUENCE]             NVARCHAR (255) NULL,
    [TRAIN_CATEOGARY]            NVARCHAR (20)  NULL,
    [ORIGIN_CODE]                NVARCHAR (5)   NULL,
    [DESTINATION_CODE]           NVARCHAR (5)   NULL,
    [PLATFORM_END]               NVARCHAR (4)   NULL,
    [TADB_SEND_DATA]             NVARCHAR (1)   NULL,
    [CGDB_SEND_DATA]             NVARCHAR (1)   NULL,
    [ANNOUNCEMENT]               INT            NULL,
    [VIA1_CODE]                  NVARCHAR (5)   NULL,
    [VIA2_CODE]                  NVARCHAR (105) NULL,
    [VIA3_CODE]                  NVARCHAR (5)   NULL,
    [VIA4_CODE]                  NVARCHAR (5)   NULL,
    [REGIONAL_BITMAP]            NVARCHAR (MAX) NULL,
    [MERGED_TRAIN]               NVARCHAR (255) NULL,
    [MERGED_POS]                 NVARCHAR (255) NULL,
    [TRAIN_SORT_TIME]            NVARCHAR (255) NULL,
    [ADFlag]                     NVARCHAR (10)  NULL,
    [stnSrNo]                    INT            NULL,
    [STD]                        DATETIME       NULL,
    [DIV_HELD_TERM_STATION_CODE] NVARCHAR (10)  NULL,
    [trainReversalFlag]          BIT            DEFAULT ((0)) NOT NULL,
    [MergedTrainEnglish]         NVARCHAR (MAX) NULL,
    [MergedTrainHindi]           NVARCHAR (MAX) NULL,
    [MergedTrainRegional]        NVARCHAR (MAX) NULL,
    CONSTRAINT [TRAINUPDATEDDATA$PrimaryKey] PRIMARY KEY CLUSTERED ([TRAIN_NUMBER] ASC)
);


GO
ALTER TABLE [dbo].[TRAINUPDATEDDATA] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_TRAINUPDATEDDATA_Sync
ON dbo.TRAINUPDATEDDATA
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
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'TRAINUPDATEDDATA',
        CONVERT(NVARCHAR(450), I.TRAIN_NUMBER),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.TRAIN_NUMBER = I.TRAIN_NUMBER
    WHERE D.TRAIN_NUMBER IS NULL;


    /* ================= UPDATE ================= */

    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'TRAINUPDATEDDATA',
        CONVERT(NVARCHAR(450), I.TRAIN_NUMBER),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.TRAIN_NUMBER = I.TRAIN_NUMBER;


    /* ================= DELETE ================= */

    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'TRAINUPDATEDDATA',
        CONVERT(NVARCHAR(450), D.TRAIN_NUMBER),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.TRAIN_NUMBER = D.TRAIN_NUMBER
    WHERE I.TRAIN_NUMBER IS NULL;


    /* ================= REMOVE TOMBSTONE ================= */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'TRAINUPDATEDDATA'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.TRAIN_NUMBER);


    /* ================= TOMBSTONE ================= */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.TRAIN_NUMBER) AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.TRAIN_NUMBER = D.TRAIN_NUMBER
        WHERE I.TRAIN_NUMBER IS NULL
    ) AS Source

    ON Target.TableName = 'TRAINUPDATEDDATA'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'TRAINUPDATEDDATA'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )

    WHEN NOT MATCHED THEN
        INSERT
        (TableName, PrimaryKeyValue, ChangedAt, ChangedBy, ChangeId)
        VALUES
        (
            'TRAINUPDATEDDATA',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'TRAINUPDATEDDATA'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;
GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_NAME_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_NAME_HINDI]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_HINDI';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_NAME_REGIONAL]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_REGIONAL';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[SCHEDULE_ARRIVAL_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'SCHEDULE_ARRIVAL_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[ACTUAL_ARRIVAL_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'ACTUAL_ARRIVAL_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[SCHEDULE_DEPARTURE_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'SCHEDULE_DEPARTURE_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[ACTUAL_DEPARTURE_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'ACTUAL_DEPARTURE_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[SCHEDULE_PLATFORM_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'SCHEDULE_PLATFORM_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[ACTUAL_PLATFORM_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'ACTUAL_PLATFORM_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[LATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'LATE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_TYPE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_TYPE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_STATUS_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_STATUS_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_STATUS_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_STATUS_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_DATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_DATE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[COACH_SEQUENCE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'COACH_SEQUENCE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_CATEOGARY]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_CATEOGARY';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[ORIGIN_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'ORIGIN_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[DESTINATION_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'DESTINATION_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[PLATFORM_END]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'PLATFORM_END';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TADB_SEND_DATA]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TADB_SEND_DATA';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[CGDB_SEND_DATA]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'CGDB_SEND_DATA';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[VIA1_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'VIA1_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[VIA2_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'VIA2_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[VIA3_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'VIA3_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[VIA4_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'VIA4_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[REGIONAL_BITMAP]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'REGIONAL_BITMAP';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[MERGED_TRAIN]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'MERGED_TRAIN';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[MERGED_POS]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'MERGED_POS';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[TRAIN_SORT_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'COLUMN', @level2name = N'TRAIN_SORT_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINUPDATEDDATA].[PrimaryKey]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINUPDATEDDATA', @level2type = N'CONSTRAINT', @level2name = N'TRAINUPDATEDDATA$PrimaryKey';

