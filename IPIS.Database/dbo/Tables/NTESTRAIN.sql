CREATE TABLE [dbo].[NTESTRAIN] (
    [TRAIN_NUMBER]            NVARCHAR (5)   NOT NULL,
    [SCHEDULE_ARRIVAL_TIME]   DATETIME2 (0)  NULL,
    [ACTUAL_ARRIVAL_TIME]     DATETIME2 (0)  NULL,
    [SCHEDULE_DEPARTURE_TIME] DATETIME2 (0)  NULL,
    [ACTUAL_DEPARTURE_TIME]   DATETIME2 (0)  NULL,
    [ACTUAL_PLATFORM_NUMBER]  NVARCHAR (2)   NULL,
    [LATE]                    NVARCHAR (5)   NULL,
    [TRAIN_DATE]              NVARCHAR (20)  NULL,
    [TRAIN_SORT_TIME]         NVARCHAR (255) NULL,
    CONSTRAINT [NTESTRAIN$PrimaryKey] PRIMARY KEY CLUSTERED ([TRAIN_NUMBER] ASC)
);


GO
ALTER TABLE [dbo].[NTESTRAIN] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[TRAIN_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'TRAIN_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[SCHEDULE_ARRIVAL_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'SCHEDULE_ARRIVAL_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[ACTUAL_ARRIVAL_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'ACTUAL_ARRIVAL_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[SCHEDULE_DEPARTURE_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'SCHEDULE_DEPARTURE_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[ACTUAL_DEPARTURE_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'ACTUAL_DEPARTURE_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[ACTUAL_PLATFORM_NUMBER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'ACTUAL_PLATFORM_NUMBER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[LATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'LATE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[TRAIN_DATE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'TRAIN_DATE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[TRAIN_SORT_TIME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'COLUMN', @level2name = N'TRAIN_SORT_TIME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[NTESTRAIN].[PrimaryKey]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'NTESTRAIN', @level2type = N'CONSTRAINT', @level2name = N'NTESTRAIN$PrimaryKey';

