CREATE TABLE [dbo].[ACCESS_RIGHTS] (
    [ACCESS_ID]         INT            IDENTITY (1, 1) NOT NULL,
    [USER_TYPE]         NVARCHAR (225) NULL,
    [TRAIN_ENTRY]       INT            NULL,
    [VDC]               INT            NULL,
    [HUB_CONFIGURATION] INT            NULL,
    [GENERAL_MESSAGE]   INT            NULL,
    [PLAY_ANNOUNCEMENT] INT            NULL,
    [REDUNDANT_PC]      INT            NULL,
    [ADMIN_SETTINGS]    INT            NULL,
    [CCTV_DISPLAY]      INT            NULL,
    [USER_SETTING]      INT            NULL,
    [TADB_CGDB_SEND]    INT            NULL,
    [IsActive]          INT            NULL,
    PRIMARY KEY CLUSTERED ([ACCESS_ID] ASC)
);


GO
ALTER TABLE [dbo].[ACCESS_RIGHTS] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_ACCESS_RIGHTS_Sync
ON dbo.ACCESS_RIGHTS
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;


    IF TRY_CAST(
           SESSION_CONTEXT(N'SyncApply')
           AS BIT
       ) = 1
    BEGIN
        RETURN;
    END;



    DECLARE @NodeId VARCHAR(20);

    SELECT @NodeId = LocalNodeId
    FROM dbo.SyncConfiguration
    WHERE ConfigId = 1;


    DECLARE @ChangedAt DATETIME2(7);

    SET @ChangedAt = SYSUTCDATETIME();


    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'ACCESS_RIGHTS',
        CONVERT(NVARCHAR(450), I.ACCESS_ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.ACCESS_ID = I.ACCESS_ID
    WHERE D.ACCESS_ID IS NULL;

    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'ACCESS_RIGHTS',
        CONVERT(NVARCHAR(450), I.ACCESS_ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.ACCESS_ID = I.ACCESS_ID;


    INSERT INTO dbo.SyncChange
    (
        TableName,
        PrimaryKeyValue,
        Operation,
        ChangedAt,
        ChangedBy
    )
    SELECT
        'ACCESS_RIGHTS',
        CONVERT(NVARCHAR(450), D.ACCESS_ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.ACCESS_ID = D.ACCESS_ID
    WHERE I.ACCESS_ID IS NULL;



    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'ACCESS_RIGHTS'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.ACCESS_ID);


    /* =====================================================
       Tombstone for DELETE
       ===================================================== */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.ACCESS_ID)
                AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.ACCESS_ID = D.ACCESS_ID
        WHERE I.ACCESS_ID IS NULL
    ) AS Source
    ON Target.TableName = 'ACCESS_RIGHTS'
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
                WHERE SC.TableName = 'ACCESS_RIGHTS'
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
            'ACCESS_RIGHTS',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'ACCESS_RIGHTS'
                  AND SC.PrimaryKeyValue =
                      Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END