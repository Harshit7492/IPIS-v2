
CREATE PROC USP_GET_ALL_DEVICE_IPS
AS
BEGIN
    SET NOCOUNT ON;
	 
    SELECT 
        HUB_IP AS IP_ADDRESS,
        'PDC' AS DEVICE_TYPE
    FROM HUBCONFIG WITH (NOLOCK)
    WHERE HUB_IP IS NOT NULL AND HUB_IP <> ''

    UNION ALL
	 
    SELECT 
        BOARD_IP AS IP_ADDRESS,
        'TADB' AS DEVICE_TYPE
    FROM BOARDSETTING WITH (NOLOCK)
    WHERE IsActive = 1
      AND BOARD_NAME != 'Coach Guidance Display Board'
      AND BOARD_IP IS NOT NULL
      AND BOARD_IP <> ''

    UNION ALL
	 
    SELECT 
        '10.0.' + CAST(BS.PF_NO AS VARCHAR) + '.' +
        RIGHT(x.pf.value('.', 'VARCHAR(50)'), 
              CHARINDEX('+', REVERSE(x.pf.value('.', 'VARCHAR(50)')) + '+') - 1) AS IP_ADDRESS,
        'CGDB' AS DEVICE_TYPE
    FROM BOARDSETTING BS WITH (NOLOCK)
    CROSS APPLY
    (
        SELECT CAST('<x>' + REPLACE(BS.SELECTED_PF, ',', '</x><x>') + '</x>' AS XML) AS xmlData
    ) AS A
    CROSS APPLY xmlData.nodes('/x') AS x(pf)
    WHERE BS.IsActive = 1
      AND BS.BOARD_NAME = 'Coach Guidance Display Board'
      AND BS.SELECTED_PF IS NOT NULL
      AND BS.SELECTED_PF <> '';

END