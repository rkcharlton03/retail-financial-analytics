-- Run in SSMS SQLCMD Mode or sqlcmd. Supply StagingCsv as an absolute server-readable path.
-- Dedicated project database only. Reload replaces the project's staging table.
-- SQL Server 2017+ CSV support; the original project used SQL Server 2025.
USE master;
GO
IF DB_ID(N'RetailFinancialAnalytics') IS NULL
    CREATE DATABASE RetailFinancialAnalytics;
GO
USE RetailFinancialAnalytics;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

DROP TABLE IF EXISTS #StageLoad;
CREATE TABLE #StageLoad (
    ticker nvarchar(12), metric nvarchar(256), label nvarchar(512),
    description nvarchar(4000), unit nvarchar(80), [start] nvarchar(40),
    [end] nvarchar(40), val nvarchar(80), accn nvarchar(40), fy nvarchar(20),
    fp nvarchar(20), form nvarchar(30), filed nvarchar(40), frame nvarchar(40)
);

BULK INSERT #StageLoad
FROM '$(StagingCsv)'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', FIELDTERMINATOR = ',',
      ROWTERMINATOR = '0x0a', CODEPAGE = '65001', KEEPNULLS, MAXERRORS = 0);

-- Fail before replacing existing data if the bundled snapshot does not load exactly.
IF (SELECT COUNT(*) FROM #StageLoad) <> 75665
    OR (SELECT COUNT(*) FROM #StageLoad WHERE ticker = 'WMT') <> 25332
    OR (SELECT COUNT(*) FROM #StageLoad WHERE ticker = 'TGT') <> 25506
    OR (SELECT COUNT(*) FROM #StageLoad WHERE ticker = 'COST') <> 24827
    THROW 50001, 'Unexpected staging population. Check file path and CSV import.', 1;

IF EXISTS (SELECT 1 FROM #StageLoad
    WHERE NULLIF(TRIM(ticker),'') IS NULL OR NULLIF(TRIM(metric),'') IS NULL
       OR NULLIF(TRIM(unit),'') IS NULL OR NULLIF(TRIM(accn),'') IS NULL
       OR TRY_CONVERT(date,NULLIF(TRIM([end]),'')) IS NULL
       OR TRY_CONVERT(date,NULLIF(TRIM(filed),'')) IS NULL
       OR TRY_CONVERT(decimal(28,8),NULLIF(TRIM(val),'')) IS NULL
       OR (NULLIF(TRIM([start]),'') IS NOT NULL AND TRY_CONVERT(date,[start]) IS NULL)
       OR (NULLIF(TRIM(fy),'') IS NOT NULL AND TRY_CONVERT(int,fy) IS NULL))
    THROW 50002, 'Invalid required value or type conversion in staging.', 1;

BEGIN TRY
    BEGIN TRANSACTION;
    DROP TABLE IF EXISTS dbo.Retail_CompanyFacts_Staging;
    SELECT ticker, metric, NULLIF(label,'') AS label, NULLIF(description,'') AS description,
           unit, NULLIF([start],'') AS [start], [end], val, accn,
           NULLIF(fy,'') AS fy, NULLIF(fp,'') AS fp, form, filed, NULLIF(frame,'') AS frame
    INTO dbo.Retail_CompanyFacts_Staging
    FROM #StageLoad;
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
DROP TABLE #StageLoad;
SELECT ticker, COUNT(*) AS Row_Count FROM dbo.Retail_CompanyFacts_Staging GROUP BY ticker;
