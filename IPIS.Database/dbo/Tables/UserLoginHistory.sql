CREATE TABLE [dbo].[UserLoginHistory] (
    [ID]             INT           IDENTITY (1, 1) NOT NULL,
    [UserName]       VARCHAR (200) NULL,
    [LogInDateTime]  DATETIME      NULL,
    [LogOutDateTime] DATETIME      NULL,
    [UserId]         INT           NULL,
    [UserAccessId]   INT           NULL,
    CONSTRAINT [PK_UserLoginHistory] PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO
ALTER TABLE [dbo].[UserLoginHistory] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_UserLoginHistory_Sync
ON dbo.UserLoginHistory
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
        'UserLoginHistory',
        CONVERT(NVARCHAR(450), I.ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D ON D.ID = I.ID
    WHERE D.ID IS NULL;


    /* ================= UPDATE ================= */

    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'UserLoginHistory',
        CONVERT(NVARCHAR(450), I.ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D ON D.ID = I.ID;


    /* ================= DELETE ================= */

    INSERT INTO dbo.SyncChange
    (TableName, PrimaryKeyValue, Operation, ChangedAt, ChangedBy)
    SELECT
        'UserLoginHistory',
        CONVERT(NVARCHAR(450), D.ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I ON I.ID = D.ID
    WHERE I.ID IS NULL;


    /* ================= REMOVE TOMBSTONE ================= */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'UserLoginHistory'
       AND T.PrimaryKeyValue = CONVERT(NVARCHAR(450), I.ID);


    /* ================= TOMBSTONE ================= */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.ID) AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I ON I.ID = D.ID
        WHERE I.ID IS NULL
    ) AS Source

    ON Target.TableName = 'UserLoginHistory'
       AND Target.PrimaryKeyValue = Source.PrimaryKeyValue

    WHEN MATCHED THEN
        UPDATE SET
            ChangedAt = @ChangedAt,
            ChangedBy = @NodeId,
            ChangeId =
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'UserLoginHistory'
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
            'UserLoginHistory',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'UserLoginHistory'
                  AND SC.PrimaryKeyValue = Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END;