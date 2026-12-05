CREATE TABLE [dbo].[BOARDSETTING] (
    [BOARD_ID]             INT            IDENTITY (1, 1) NOT NULL,
    [HUB_ID]               INT            NULL,
    [NODE_ID]              INT            NULL,
    [BOARD_NAME]           NVARCHAR (225) NULL,
    [BOARD_IP]             NVARCHAR (225) NULL,
    [BOARD_LINE]           INT            NULL,
    [BOARD_LOCATION]       NVARCHAR (225) NULL,
    [PF_NO]                NVARCHAR (50)  NULL,
    [SELECTED_PF]          NVARCHAR (225) NULL,
    [PLATEFORM_DATA]       NVARCHAR (225) NULL,
    [LANGUAGES]            NVARCHAR (500) NULL,
    [BOTTOM_MESSAGE]       NVARCHAR (225) NULL,
    [DISPLAY_EFFECT]       NVARCHAR (225) NULL,
    [FONT_SIZE]            INT            NULL,
    [BOARD_SIZE]           VARCHAR (200)  NULL,
    [DELAYTIME]            INT            NULL,
    [VIDEO_TYPE]           NVARCHAR (225) NULL,
    [SCROLLING_SPEED]      NVARCHAR (225) NULL,
    [LETTER_GAP]           INT            NULL,
    [DISPLAY_TYPE]         NVARCHAR (225) NULL,
    [IsActive]             INT            NULL,
    [Intensity]            INT            DEFAULT ((10)) NOT NULL,
    [RST_Soft_Reset]       BIT            DEFAULT ((0)) NOT NULL,
    [Health_Status]        BIT            NULL,
    [DTO]                  NVARCHAR (100) NULL,
    [MODULE_IPS]           VARCHAR (255)  NULL,
    [SHOW_MANUAL_MESSAGES] BIT            DEFAULT ((1)) NOT NULL,
    [SHOW_TIME]            BIT            DEFAULT ((0)) NOT NULL,
    [SHOW_COACHES]         BIT            DEFAULT ((0)) NOT NULL,
    PRIMARY KEY CLUSTERED ([BOARD_ID] ASC)
);


GO
ALTER TABLE [dbo].[BOARDSETTING] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO

CREATE   TRIGGER dbo.trg_BOARDSETTING_Sync
ON dbo.BOARDSETTING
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
        'BOARDSETTING',
        CONVERT(NVARCHAR(450), I.BOARD_ID),
        'I',
        @ChangedAt,
        @NodeId
    FROM inserted I
    LEFT JOIN deleted D
        ON D.BOARD_ID = I.BOARD_ID
    WHERE D.BOARD_ID IS NULL;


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
        'BOARDSETTING',
        CONVERT(NVARCHAR(450), I.BOARD_ID),
        'U',
        @ChangedAt,
        @NodeId
    FROM inserted I
    INNER JOIN deleted D
        ON D.BOARD_ID = I.BOARD_ID;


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
        'BOARDSETTING',
        CONVERT(NVARCHAR(450), D.BOARD_ID),
        'D',
        @ChangedAt,
        @NodeId
    FROM deleted D
    LEFT JOIN inserted I
        ON I.BOARD_ID = D.BOARD_ID
    WHERE I.BOARD_ID IS NULL;


    /* =====================================================
       Remove tombstone when inserted again
       ===================================================== */

    DELETE T
    FROM dbo.SyncTombstone T
    INNER JOIN inserted I
        ON T.TableName = 'BOARDSETTING'
       AND T.PrimaryKeyValue =
           CONVERT(NVARCHAR(450), I.BOARD_ID);


    /* =====================================================
       Tombstone for DELETE
       ===================================================== */

    MERGE dbo.SyncTombstone AS Target
    USING
    (
        SELECT
            CONVERT(NVARCHAR(450), D.BOARD_ID)
                AS PrimaryKeyValue
        FROM deleted D
        LEFT JOIN inserted I
            ON I.BOARD_ID = D.BOARD_ID
        WHERE I.BOARD_ID IS NULL
    ) AS Source
    ON Target.TableName = 'BOARDSETTING'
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
                WHERE SC.TableName = 'BOARDSETTING'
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
            'BOARDSETTING',
            Source.PrimaryKeyValue,
            @ChangedAt,
            @NodeId,
            (
                SELECT MAX(SC.ChangeId)
                FROM dbo.SyncChange SC
                WHERE SC.TableName = 'BOARDSETTING'
                  AND SC.PrimaryKeyValue =
                      Source.PrimaryKeyValue
                  AND SC.Operation = 'D'
                  AND SC.ChangedAt = @ChangedAt
            )
        );

END