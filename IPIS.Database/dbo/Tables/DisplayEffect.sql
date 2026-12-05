CREATE TABLE [dbo].[DisplayEffect] (
    [EFFECT_ID]    INT            IDENTITY (1, 1) NOT NULL,
    [EFFECT_VALUE] NVARCHAR (225) NULL,
    [EFFECT_NAME]  NVARCHAR (225) NULL,
    PRIMARY KEY CLUSTERED ([EFFECT_ID] ASC)
);


GO

CREATE   TRIGGER dbo.trg_DisplayEffect_Sync
ON dbo.DisplayEffect
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;


    /* =====================================================
       Ignore changes coming from synchronization
       ===================================================== */

    IF TRY_CAST(
           SESSION_CONTEXT(N'SyncApply')
           AS BIT
       ) = 1
    BEGIN
        RETURN;
    END;


    /* =====================================================
       Get Local Node ID
       ===================================================== */

    DECLARE @NodeId VARCHAR(20);

    SELECT @NodeId = LocalNodeId
    FROM dbo.SyncConfiguration
    WHERE ConfigId = 1;


    DECLARE @ChangedAt DATETIME2(7);

    SET @ChangedAt = SYSUTCDATETIME();


    /* =====================================================
       INSERT
       ===================================================== */

    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'DisplayEffect',
        CONVERT(NVARCHAR(450), I.EFFECT_ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.EFFECT_ID = I.EFFECT_ID
    WHERE D.EFFECT_ID IS NULL;


    /* =====================================================
       UPDATE
       ===================================================== */

    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'DisplayEffect',
        CONVERT(NVARCHAR(450), I.EFFECT_ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.EFFECT_ID = I.EFFECT_ID;


    /* =====================================================
       DELETE
       ===================================================== */

    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'DisplayEffect',
        CONVERT(NVARCHAR(450), D.EFFECT_ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.EFFECT_ID = D.EFFECT_ID
    WHERE I.EFFECT_ID IS NULL;


    /* =====================================================
       Remove tombstone when inserted again
       ===================================================== */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'DisplayEffect'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.EFFECT_ID);


    /* =====================================================
       Tombstone for DELETE
       ===================================================== */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.EFFECT_ID)
                AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.EFFECT_ID = D.EFFECT_ID
        WHERE I.EFFECT_ID IS NULL
    ) AS Source

    ON Target.TableName = 'DisplayEffect'
       AND Target.PrimaryKeyValue =
           Source.PrimaryKeyValue


    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'DisplayEffect'
                  AND SC.PrimaryKeyValue =
                      Source.PrimaryKeyValue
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
            'DisplayEffect',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'DisplayEffect'
                  AND SC.PrimaryKeyValue =
                      Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;