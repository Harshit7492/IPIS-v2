CREATE TABLE [dbo].[GENERALMESSAGE] (
    [MESSAGE_CODE]        NVARCHAR (50)  NOT NULL,
    [MESSAGE_ENGLISH]     NVARCHAR (500) NULL,
    [MESSAGE_HINDI]       NVARCHAR (500) NULL,
    [MESSAGE_REGIONAL]    NVARCHAR (500) NULL,
    [SOUND_ENGLISH]       NVARCHAR (255) NULL,
    [SOUND_HINDI]         NVARCHAR (255) NULL,
    [SOUND_REGIONAL]      NVARCHAR (255) NULL,
    [DISPLAY_STATUS]      BIT            DEFAULT ((0)) NOT NULL,
    [REGIONAL_BITMAP]     NVARCHAR (255) NULL,
    [MESSAGE_FOR_DISPLAY] NVARCHAR (500) NULL,
    [LIVE_STATUS]         BIT            DEFAULT ((0)) NOT NULL,
    [BottomMessageFont]   NVARCHAR (255) NULL,
    [MESSAGE_ID]          INT            IDENTITY (1, 1) NOT NULL,
    CONSTRAINT [PK_GENERALMESSAGE] PRIMARY KEY CLUSTERED ([MESSAGE_ID] ASC)
);


GO
ALTER TABLE [dbo].[GENERALMESSAGE] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_GENERALMESSAGE_Sync
ON dbo.GENERALMESSAGE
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
        'GENERALMESSAGE',
        CONVERT(NVARCHAR(450), I.MESSAGE_ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.MESSAGE_ID = I.MESSAGE_ID
    WHERE D.MESSAGE_ID IS NULL;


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
        'GENERALMESSAGE',
        CONVERT(NVARCHAR(450), I.MESSAGE_ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.MESSAGE_ID = I.MESSAGE_ID;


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
        'GENERALMESSAGE',
        CONVERT(NVARCHAR(450), D.MESSAGE_ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.MESSAGE_ID = D.MESSAGE_ID
    WHERE I.MESSAGE_ID IS NULL;


    /* =====================================================
       Remove tombstone when inserted again
       ===================================================== */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'GENERALMESSAGE'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.MESSAGE_ID);


    /* =====================================================
       Tombstone for DELETE
       ===================================================== */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.MESSAGE_ID)
                AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.MESSAGE_ID = D.MESSAGE_ID
        WHERE I.MESSAGE_ID IS NULL
    ) AS Source

    ON Target.TableName = 'GENERALMESSAGE'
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
                WHERE SC.TableName = 'GENERALMESSAGE'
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
            'GENERALMESSAGE',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'GENERALMESSAGE'
                  AND SC.PrimaryKeyValue =
                      Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;