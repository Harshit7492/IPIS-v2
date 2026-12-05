CREATE TABLE [dbo].[PLATFORMEND] (
    [PF_END] NVARCHAR (5) NULL,
    [ID]     INT          IDENTITY (1, 1) NOT NULL,
    CONSTRAINT [PK_PLATFORMEND] PRIMARY KEY CLUSTERED ([ID] ASC),
    CONSTRAINT [SSMA_CC$PLATFORMEND$PF_END$disallow_zero_length] CHECK (len([PF_END])>(0))
);


GO
ALTER TABLE [dbo].[PLATFORMEND] ENABLE CHANGE_TRACKING WITH (TRACK_COLUMNS_UPDATED = ON);


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[PLATFORMEND]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'PLATFORMEND';


GO
EXECUTE sp_addextendedproperty @name = N'MS_SSMA_SOURCE', @value = N'FIEM_IPIS.[PLATFORMEND].[PF_END]', @level0type = N'SCHEMA', @level0name = N'dbo', @level1type = N'TABLE', @level1name = N'PLATFORMEND', @level2type = N'COLUMN', @level2name = N'PF_END';

