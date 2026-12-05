CREATE TABLE [dbo].[LOGVDC] (
    [LOG_DATE]             DATETIME2 (0)  NULL,
    [USER_NAME]            NVARCHAR (25)  NULL,
    [USER_TYPE]            NVARCHAR (20)  NULL,
    [TRAIN_NUMBER]         NVARCHAR (5)   NULL,
    [TRAIN_NAME_ENGLISH]   NVARCHAR (500) NULL,
    [ARRIVAL_TIME]         DATETIME2 (0)  NULL,
    [DEPARTURE_TIME]       DATETIME2 (0)  NULL,
    [TRAIN_STATUS_ENGLISH] NVARCHAR (50)  NULL,
    [PLATFORM_NUMBER]      NVARCHAR (2)   NULL,
    [BOARD_NAME]           NVARCHAR (50)  NULL,
    [DATA_STATUS]          NVARCHAR (100) NULL,
    [COACH_SEQUENCE]       NVARCHAR (255) NULL,
    [TRAIN_DATE]           NVARCHAR (50)  NULL,
    [ID]                   INT            IDENTITY (1, 1) NOT NULL,
    CONSTRAINT [PK_LOGVDC] PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO
ALTER TABLE [dbo].[LOGVDC] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_LOGVDC_Sync
ON dbo.LOGVDC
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
        'LOGVDC',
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
        'LOGVDC',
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
        'LOGVDC',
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
        ON T.TableName = 'LOGVDC'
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

    ON Target.TableName = 'LOGVDC'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LOGVDC'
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
            'LOGVDC',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'LOGVDC'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;