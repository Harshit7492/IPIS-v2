CREATE TABLE [dbo].[Vendors] (
    [Id]         INT            IDENTITY (1, 1) NOT NULL,
    [VendorName] NVARCHAR (255) NOT NULL,
    [VendorCode] NVARCHAR (100) NOT NULL,
    [IsActive]   BIT            DEFAULT ((1)) NOT NULL,
    [CreatedOn]  DATETIME2 (7)  DEFAULT (getdate()) NOT NULL,
    [UpdatedOn]  DATETIME2 (7)  NULL,
    PRIMARY KEY CLUSTERED ([Id] ASC),
    UNIQUE NONCLUSTERED ([VendorCode] ASC)
);


GO

CREATE   TRIGGER dbo.trg_Vendors_Sync
ON dbo.Vendors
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
        'Vendors',
        CONVERT(NVARCHAR(450), I.Id),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D ON D.Id = I.Id
    WHERE D.Id IS NULL;


    /* ================= UPDATE ================= */

    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'Vendors',
        CONVERT(NVARCHAR(450), I.Id),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D ON D.Id = I.Id;


    /* ================= DELETE ================= */

    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'Vendors',
        CONVERT(NVARCHAR(450), D.Id),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I ON I.Id = D.Id
    WHERE I.Id IS NULL;


    /* ================= REMOVE TOMBSTONE ================= */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'Vendors'
       AND T.PrimaryKeyValue = CONVERT(NVARCHAR(450), I.Id);


    /* ================= TOMBSTONE ================= */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.Id) AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I ON I.Id = D.Id
        WHERE I.Id IS NULL
    ) AS Source

    ON Target.TableName = 'Vendors'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'Vendors'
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
            'Vendors',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'Vendors'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;