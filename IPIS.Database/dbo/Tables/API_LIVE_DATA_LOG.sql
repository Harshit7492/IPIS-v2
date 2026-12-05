CREATE TABLE [dbo].[API_LIVE_DATA_LOG] (
    [ID]          BIGINT         IDENTITY (1, 1) NOT NULL,
    [VendorName]  NVARCHAR (50)  NULL,
    [DeviceType]  NVARCHAR (20)  NULL,
    [DeviceIP]    NVARCHAR (50)  NULL,
    [DisplayType] NVARCHAR (20)  NULL,
    [DisplayIP]   NVARCHAR (50)  NULL,
    [PF]          NVARCHAR (10)  NULL,
    [HSR]         NVARCHAR (MAX) NULL,
    [INT]         NVARCHAR (10)  NULL,
    [IsPDC]       BIT            NULL,
    [Json]        NVARCHAR (MAX) NULL,
    [LogTime]     DATETIME       DEFAULT (getdate()) NULL,
    PRIMARY KEY CLUSTERED ([ID] ASC)
);

