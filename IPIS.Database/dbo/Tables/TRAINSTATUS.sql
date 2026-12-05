CREATE TABLE [dbo].[TRAINSTATUS] (
    [Id]                      INT            IDENTITY (1, 1) NOT NULL,
    [STATUS_CODE]             NVARCHAR (4)   NOT NULL,
    [STATUS_ENGLISH]          NVARCHAR (50)  NOT NULL,
    [STATUS_ENGLISH_DISPLAY]  NVARCHAR (50)  NULL,
    [STATUS_HINDI_DISPLAY]    NVARCHAR (50)  NULL,
    [STATUS_REGIONAL_DISPLAY] NVARCHAR (50)  NULL,
    [SEQUENCE]                NVARCHAR (250) NULL,
    [SR_NO]                   INT            CONSTRAINT [DF__TRAINSTAT__SR_NO__3F466844] DEFAULT ((0)) NULL,
    [RegionalStatus]          NVARCHAR (255) NULL,
    [RegionalStatusBitmap]    NVARCHAR (MAX) NULL,
    [StatusColour]            NVARCHAR (255) NULL,
    [Status]                  INT            NULL,
    [STA_StatusCode]          NVARCHAR (50)  NULL,
    [DISPLAY_REGIONAL_STATUS] NVARCHAR (255) NULL,
    CONSTRAINT [PK_TRAINSTATUS] PRIMARY KEY CLUSTERED ([Id] ASC),
    CONSTRAINT [SSMA_CC$TRAINSTATUS$RegionalStatus$disallow_zero_length] CHECK (len([RegionalStatus])>(0)),
    CONSTRAINT [SSMA_CC$TRAINSTATUS$RegionalStatusBitmap$disallow_zero_length] CHECK (len([RegionalStatusBitmap])>(0))
);


GO
ALTER TABLE [dbo].[TRAINSTATUS] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_TRAINSTATUS_Sync
ON dbo.TRAINSTATUS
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
        'TRAINSTATUS',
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
        'TRAINSTATUS',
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
        'TRAINSTATUS',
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
        ON T.TableName = 'TRAINSTATUS'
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

    ON Target.TableName = 'TRAINSTATUS'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'TRAINSTATUS'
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
            'TRAINSTATUS',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'TRAINSTATUS'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;
GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[STATUS_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'STATUS_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[STATUS_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'STATUS_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[STATUS_ENGLISH_DISPLAY]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'STATUS_ENGLISH_DISPLAY';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[STATUS_HINDI_DISPLAY]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'STATUS_HINDI_DISPLAY';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[STATUS_REGIONAL_DISPLAY]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'STATUS_REGIONAL_DISPLAY';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[SEQUENCE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'SEQUENCE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[SR_NO]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'SR_NO';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[RegionalStatus]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'RegionalStatus';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TRAINSTATUS].[RegionalStatusBitmap]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TRAINSTATUS', @level2type = N'COLUMN', @level2name = N'RegionalStatusBitmap';

