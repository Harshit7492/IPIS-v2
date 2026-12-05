CREATE TABLE [dbo].[HUBCONFIG] (
    [ID]            INT            IDENTITY (1, 1) NOT NULL,
    [HUB_ID]        INT            NULL,
    [NODE_NAME]     NVARCHAR (255) NULL,
    [PF_ID]         INT            NULL,
    [HUB_IP]        NVARCHAR (255) NULL,
    [STATUS]        INT            NULL,
    [Health_Status] BIT            NULL,
    [HubIPDownLink] NVARCHAR (50)  NULL,
    PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO
ALTER TABLE [dbo].[HUBCONFIG] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_HUBCONFIG_Sync
ON dbo.HUBCONFIG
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
        'HUBCONFIG',
        CONVERT(NVARCHAR(450), I.ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.ID = I.ID
    WHERE D.ID IS NULL;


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
        'HUBCONFIG',
        CONVERT(NVARCHAR(450), I.ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.ID = I.ID;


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
        'HUBCONFIG',
        CONVERT(NVARCHAR(450), D.ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.ID = D.ID
    WHERE I.ID IS NULL;


    /* =====================================================
       Remove tombstone when inserted again
       ===================================================== */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'HUBCONFIG'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.ID);


    /* =====================================================
       Tombstone for DELETE
       ===================================================== */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.ID)
                AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.ID = D.ID
        WHERE I.ID IS NULL
    ) AS Source

    ON Target.TableName = 'HUBCONFIG'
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
                WHERE SC.TableName = 'HUBCONFIG'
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
            'HUBCONFIG',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'HUBCONFIG'
                  AND SC.PrimaryKeyValue =
                      Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;