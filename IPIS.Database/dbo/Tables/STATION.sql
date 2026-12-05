CREATE TABLE [dbo].[STATION] (
    [STATION_CODE]          NVARCHAR (10) NOT NULL,
    [STATION_NAME_HINDI]    NVARCHAR (50) NULL,
    [STATION_NAME_ENGLISH]  NVARCHAR (50) NOT NULL,
    [STATION_NAME_REGIONAL] NVARCHAR (50) NULL,
    CONSTRAINT [STATION$PrimaryKey] PRIMARY KEY CLUSTERED ([STATION_CODE] ASC)
);


GO
ALTER TABLE [dbo].[STATION] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[STATION]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'STATION';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[STATION].[STATION_CODE]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'STATION', @level2type = N'COLUMN', @level2name = N'STATION_CODE';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[STATION].[STATION_NAME_HINDI]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'STATION', @level2type = N'COLUMN', @level2name = N'STATION_NAME_HINDI';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[STATION].[STATION_NAME_ENGLISH]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'STATION', @level2type = N'COLUMN', @level2name = N'STATION_NAME_ENGLISH';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[STATION].[STATION_NAME_REGIONAL]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'STATION', @level2type = N'COLUMN', @level2name = N'STATION_NAME_REGIONAL';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[STATION].[PrimaryKey]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'STATION', @level2type = N'CONSTRAINT', @level2name = N'STATION$PrimaryKey';

