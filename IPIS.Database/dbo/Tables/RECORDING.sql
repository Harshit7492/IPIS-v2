CREATE TABLE [dbo].[RECORDING] (
    [ID]       INT            IDENTITY (1, 1) NOT NULL,
    [Title]    NVARCHAR (225) NULL,
    [FileName] NVARCHAR (225) NULL,
    [logtime]  DATETIME       NULL,
    PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO

CREATE   TRIGGER dbo.trg_RECORDING_Sync
ON dbo.RECORDING
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF TRY_CAST(SESSION_CONTEXT(N'SyncApply') AS BIT) = 1
        RETURN;

    DECLARE @NodeId VARCHAR(20);
    DECLARE @ChangedAt DATETIME2(7) = SYSUTCDATETIME();

    SELECT @NodeId = LocalNodeId
    FROM dbo.SyncConfiguration
    WHERE ConfigId = 1;


    -- INSERT
    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'RECORDING',
        CONVERT(NVARCHAR(450), I.ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D ON D.ID = I.ID
    WHERE D.ID IS NULL;


    -- UPDATE
    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'RECORDING',
        CONVERT(NVARCHAR(450), I.ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D ON D.ID = I.ID;


    -- DELETE
    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'RECORDING',
        CONVERT(NVARCHAR(450), D.ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I ON I.ID = D.ID
    WHERE I.ID IS NULL;


    -- Remove old tombstone
    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'RECORDING'
       AND T.PrimaryKeyValue = CONVERT(NVARCHAR(450), I.ID);


    -- Create / Update tombstone for DELETE
    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT CONVERT(NVARCHAR(450), D.ID) AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I ON I.ID = D.ID
        WHERE I.ID IS NULL
    ) AS Source
    ON Target.TableName = 'RECORDING'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'RECORDING'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )

    WHEN NOT MATCHED THEN
        INSERT
        (TableName, PrimaryKeyValue, ChangedAt, ChangedBy, ChangeId)
        VALUES
        (
            'RECORDING',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'RECORDING'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;