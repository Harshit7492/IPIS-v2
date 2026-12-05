CREATE TABLE [dbo].[LEGENDLIST] (
    [SR_NO]        SMALLINT       IDENTITY (1, 1) NOT NULL,
    [LEGEND_CODE]  NVARCHAR (50)  NULL,
    [LEGEND]       NVARCHAR (100) NULL,
    [LEGEND_HINDI] NVARCHAR (100) NULL,
    PRIMARY KEY CLUSTERED ([SR_NO] ASC)
);


GO
ALTER TABLE [dbo].[LEGENDLIST] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_LEGENDLIST_Sync
ON dbo.LEGENDLIST
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    /* =====================================================
       Ignore changes coming from synchronization
       ===================================================== */

    IF TRY_CAST(SESSION_CONTEXT(N'SyncApply') AS BIT) = 1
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
        'LEGENDLIST',
        CONVERT(NVARCHAR(450), I.SR_NO),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.SR_NO = I.SR_NO
    WHERE D.SR_NO IS NULL;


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
        'LEGENDLIST',
        CONVERT(NVARCHAR(450), I.SR_NO),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.SR_NO = I.SR_NO;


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
        'LEGENDLIST',
        CONVERT(NVARCHAR(450), D.SR_NO),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.SR_NO = D.SR_NO
    WHERE I.SR_NO IS NULL;


    /* =====================================================
       Remove tombstone when record is inserted again
       ===================================================== */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'LEGENDLIST'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.SR_NO);


    /* =====================================================
       Create / Update Tombstone for DELETE
       ===================================================== */

    MERGE dbo.SyncTombstone AS Target

    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.SR_NO) AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.SR_NO = D.SR_NO
        WHERE I.SR_NO IS NULL
    ) AS Source

    ON Target.TableName = 'LEGENDLIST'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue


    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LEGENDLIST'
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
            'LEGENDLIST',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LEGENDLIST'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;