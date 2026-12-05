CREATE TABLE [dbo].[TrueColor] (
    [ID]              INT            CONSTRAINT [DF__TrueColor__ID__4222D4EF] DEFAULT ((0)) NOT NULL,
    [AdvType]         NVARCHAR (255) NULL,
    [FilePath]        NVARCHAR (MAX) NULL,
    [MessageEffect]   NVARCHAR (255) NULL,
    [PlayDuration]    NVARCHAR (255) NULL,
    [DisplayOrder]    NVARCHAR (255) NULL,
    [IsDeleted]       BIT            CONSTRAINT [DF__TrueColor__IsDel__44FF419A] DEFAULT ((0)) NULL,
    [IsRefresh]       INT            CONSTRAINT [DF__TrueColor__IsRef__46E78A0C] DEFAULT ((0)) NULL,
    [MessageFont]     NVARCHAR (255) NULL,
    [MessageColor]    NVARCHAR (255) NULL,
    [SL]              INT            CONSTRAINT [DF__TrueColor__SL__49C3F6B7] DEFAULT ((0)) NULL,
    [PlaylistID]      INT            NULL,
    [MessageEnglish]  NVARCHAR (MAX) NULL,
    [MessageHindi]    NVARCHAR (MAX) NULL,
    [MessageRegional] NVARCHAR (MAX) NULL,
    [DisplayStatus]   INT            NULL,
    [BottomMessage]   NVARCHAR (MAX) NULL,
    [ShowTime]        INT            NULL,
    [RepeatCount]     INT            CONSTRAINT [DF_TrueColor_RepeatCount] DEFAULT ((1)) NOT NULL,
    [UserId]          INT            NULL,
    [UserName]        NVARCHAR (255) NULL,
    CONSTRAINT [TrueColor$PrimaryKey] PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO
ALTER TABLE [dbo].[TrueColor] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_TrueColor_Sync
ON dbo.TrueColor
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
        'TrueColor',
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
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'TrueColor',
        CONVERT(NVARCHAR(450), I.ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.ID = I.ID;


    /* ================= DELETE ================= */

    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'TrueColor',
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
        ON T.TableName = 'TrueColor'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.ID);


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

    ON Target.TableName = 'TrueColor'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'TrueColor'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )

    WHEN NOT MATCHED THEN
        INSERT
        (TableName, PrimaryKeyValue, ChangedAt, ChangedBy, ChangeId)
        VALUES
        (
            'TrueColor',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'TrueColor'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;
GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[ID]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'ID';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[AdvType]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'AdvType';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[FilePath]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'FilePath';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[MessageEffect]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'MessageEffect';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[PlayDuration]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'PlayDuration';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[DisplayOrder]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'DisplayOrder';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[IsDeleted]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'IsDeleted';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[IsRefresh]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'IsRefresh';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[MessageFont]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'MessageFont';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[MessageColor]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'MessageColor';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[SL]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'COLUMN', @level2name = N'SL';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[TrueColor].[PrimaryKey]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'TrueColor', @level2type = N'CONSTRAINT', @level2name = N'TrueColor$PrimaryKey';

