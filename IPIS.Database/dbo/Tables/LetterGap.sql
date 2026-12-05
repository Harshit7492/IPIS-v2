CREATE TABLE [dbo].[LetterGap] (
    [GAP_ID]    INT          NOT NULL,
    [GAP_VALUE] INT          NOT NULL,
    [GAP_NAME]  VARCHAR (50) NOT NULL,
    PRIMARY KEY CLUSTERED ([GAP_ID] ASC)
);


GO

CREATE   TRIGGER dbo.trg_LetterGap_Sync
ON dbo.LetterGap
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
        'LetterGap',
        CONVERT(NVARCHAR(450), I.GAP_ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.GAP_ID = I.GAP_ID
    WHERE D.GAP_ID IS NULL;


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
        'LetterGap',
        CONVERT(NVARCHAR(450), I.GAP_ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.GAP_ID = I.GAP_ID;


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
        'LetterGap',
        CONVERT(NVARCHAR(450), D.GAP_ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.GAP_ID = D.GAP_ID
    WHERE I.GAP_ID IS NULL;


    /* ============= REMOVE OLD TOMBSTONE ============= */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'LetterGap'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.GAP_ID);


    /* ================= TOMBSTONE ================= */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.GAP_ID) AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.GAP_ID = D.GAP_ID
        WHERE I.GAP_ID IS NULL
    ) AS Source

    ON Target.TableName = 'LetterGap'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LetterGap'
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
            'LetterGap',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LetterGap'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;