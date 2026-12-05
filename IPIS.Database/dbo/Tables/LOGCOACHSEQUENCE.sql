CREATE TABLE [dbo].[LOGCOACHSEQUENCE] (
    [LOG_DATE]           DATETIME2 (0)  NULL,
    [USER_NAME]          NVARCHAR (25)  NULL,
    [USER_TYPE]          NVARCHAR (20)  NULL,
    [TRAIN_NUMBER]       NVARCHAR (5)   NULL,
    [TRAIN_NAME_ENGLISH] NVARCHAR (50)  NULL,
    [COACH_SEQUENCE]     NVARCHAR (MAX) NULL,
    [PLATFORM_NUMBER]    NVARCHAR (2)   NULL,
    [SUCCESS_IDS]        NVARCHAR (250) NULL,
    [FAILED_IDS]         NVARCHAR (250) NULL,
    [TRAIN_DATE]         NVARCHAR (50)  NULL,
    [ID]                 INT            IDENTITY (1, 1) NOT NULL,
    [DATA_STATUS]        NVARCHAR (100) NULL,
    [VENDOR_NAME]        NVARCHAR (100) NULL,
    CONSTRAINT [PK_LOGCOACHSEQUENCE] PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO
ALTER TABLE [dbo].[LOGCOACHSEQUENCE] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[LOG_DATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'LOG_DATE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[USER_NAME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'USER_NAME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[USER_TYPE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'USER_TYPE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[TRAIN_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'TRAIN_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[TRAIN_NAME_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'TRAIN_NAME_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[COACH_SEQUENCE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'COACH_SEQUENCE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[PLATFORM_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'PLATFORM_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[SUCCESS_IDS]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'SUCCESS_IDS';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[FAILED_IDS]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'FAILED_IDS';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[LOGCOACHSEQUENCE].[TRAIN_DATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'LOGCOACHSEQUENCE', @level2type = N'COLUMN', @level2name = N'TRAIN_DATE';

