CREATE TABLE [dbo].[REDUNDANT] (
    [SR_NO]           INT            NULL,
    [HOST_NAME]       NVARCHAR (50)  NULL,
    [HOST_IP]         NVARCHAR (50)  NULL,
    [REDUDANT_SERVER] NVARCHAR (50)  NULL,
    [REDUDANT_IP]     NVARCHAR (255) NULL,
    [ID]              INT            IDENTITY (1, 1) NOT NULL,
    CONSTRAINT [PK_REDUNDANT] PRIMARY KEY CLUSTERED ([ID] ASC)
);


GO
ALTER TABLE [dbo].[REDUNDANT] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[REDUNDANT]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'REDUNDANT';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[REDUNDANT].[SR_NO]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'REDUNDANT', @level2type = N'COLUMN', @level2name = N'SR_NO';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[REDUNDANT].[HOST_NAME]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'REDUNDANT', @level2type = N'COLUMN', @level2name = N'HOST_NAME';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[REDUNDANT].[HOST_IP]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'REDUNDANT', @level2type = N'COLUMN', @level2name = N'HOST_IP';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[REDUNDANT].[REDUDANT_SERVER]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'REDUNDANT', @level2type = N'COLUMN', @level2name = N'REDUDANT_SERVER';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[REDUNDANT].[REDUDANT_IP]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'REDUNDANT', @level2type = N'COLUMN', @level2name = N'REDUDANT_IP';

