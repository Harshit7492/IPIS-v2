CREATE TABLE [dbo].[HardDiskPass] (
    [Pass_Key] NVARCHAR (255) NULL,
    [ID]       INT            IDENTITY (1, 1) NOT NULL,
    CONSTRAINT [PK_HardDiskPass] PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO
ALTER TABLE [dbo].[HardDiskPass] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[HardDiskPass]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'HardDiskPass';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[HardDiskPass].[Pass_Key]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'HardDiskPass', @level2type = N'COLUMN', @level2name = N'Pass_Key';

