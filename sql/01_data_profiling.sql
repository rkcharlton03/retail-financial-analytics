/* Retail Financial Analytics — staging validation
   Reconstructed from completed profiling, consolidated for reproducibility.
   Read-only; does not alter staging. */
USE RetailFinancialAnalytics;
GO

-- 1. Inspect imported schema.
SELECT COLUMN_NAME, DATA_TYPE, CHARACTER_MAXIMUM_LENGTH, IS_NULLABLE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo' AND TABLE_NAME = 'Retail_CompanyFacts_Staging'
ORDER BY ORDINAL_POSITION;

-- 2. Reconcile counts with Power BI export (expected: 75,665 rows).
SELECT COUNT(*) AS Total_Rows, COUNT(DISTINCT Ticker) AS Companies,
       COUNT(DISTINCT Metric) AS Metrics
FROM dbo.Retail_CompanyFacts_Staging;
SELECT Ticker, COUNT(*) AS Row_Count
FROM dbo.Retail_CompanyFacts_Staging GROUP BY Ticker ORDER BY Row_Count DESC;

-- 3. NULL and blank counts for each field (TRIM removes ordinary spaces).
SELECT v.Column_Name, SUM(CASE WHEN v.Field_Value IS NULL THEN 1 ELSE 0 END) AS Null_Count,
       SUM(CASE WHEN TRIM(v.Field_Value) = '' THEN 1 ELSE 0 END) AS Blank_Count
FROM dbo.Retail_CompanyFacts_Staging AS s
CROSS APPLY (VALUES
 ('Ticker', CONVERT(nvarchar(max),s.Ticker)), ('Metric',s.Metric),
 ('label',s.label), ('description',s.description), ('Unit',s.Unit),
 ('start',s.[start]), ('end',s.[end]), ('val',s.val), ('accn',s.accn),
 ('fy',s.fy), ('fp',s.fp), ('form',s.form), ('filed',s.filed), ('frame',s.frame)
) AS v(Column_Name,Field_Value)
GROUP BY v.Column_Name ORDER BY v.Column_Name;

-- 4. Nonblank conversion failures (previously tested with TRY_CAST).
SELECT
 SUM(CASE WHEN NULLIF(TRIM(val),'') IS NOT NULL AND TRY_CAST(val AS decimal(28,8)) IS NULL THEN 1 ELSE 0 END) AS Invalid_Value,
 SUM(CASE WHEN NULLIF(TRIM([start]),'') IS NOT NULL AND TRY_CAST([start] AS date) IS NULL THEN 1 ELSE 0 END) AS Invalid_Start,
 SUM(CASE WHEN NULLIF(TRIM([end]),'') IS NOT NULL AND TRY_CAST([end] AS date) IS NULL THEN 1 ELSE 0 END) AS Invalid_End,
 SUM(CASE WHEN NULLIF(TRIM(filed),'') IS NOT NULL AND TRY_CAST(filed AS date) IS NULL THEN 1 ELSE 0 END) AS Invalid_Filed,
 SUM(CASE WHEN NULLIF(TRIM(fy),'') IS NOT NULL AND TRY_CAST(fy AS int) IS NULL THEN 1 ELSE 0 END) AS Invalid_FY
FROM dbo.Retail_CompanyFacts_Staging;

-- 5. Profile filing types, fiscal period, units and frames.
SELECT form, COUNT(*) AS Row_Count FROM dbo.Retail_CompanyFacts_Staging GROUP BY form ORDER BY Row_Count DESC;
SELECT fp, COUNT(*) AS Row_Count FROM dbo.Retail_CompanyFacts_Staging GROUP BY fp ORDER BY Row_Count DESC;
SELECT Unit, COUNT(*) AS Row_Count FROM dbo.Retail_CompanyFacts_Staging GROUP BY Unit ORDER BY Row_Count DESC;
SELECT frame, COUNT(*) AS Row_Count FROM dbo.Retail_CompanyFacts_Staging GROUP BY frame ORDER BY Row_Count DESC;
SELECT Metric, COUNT(*) AS Row_Count FROM dbo.Retail_CompanyFacts_Staging GROUP BY Metric ORDER BY Row_Count DESC;

-- 6. Distinct metadata counts (COUNT DISTINCT excludes NULL).
SELECT COUNT(DISTINCT label) AS Labels, COUNT(DISTINCT description) AS Descriptions,
       COUNT(DISTINCT accn) AS Accessions, COUNT(DISTINCT frame) AS Frames
FROM dbo.Retail_CompanyFacts_Staging;
SELECT COUNT(*) AS Missing_Both FROM dbo.Retail_CompanyFacts_Staging WHERE label IS NULL AND description IS NULL;
SELECT Ticker, Metric, [start], [end], fy, fp, form, filed
FROM dbo.Retail_CompanyFacts_Staging WHERE fy IS NULL OR fp IS NULL;

-- 7. Check accession-number pattern and metric whitespace.
SELECT * FROM dbo.Retail_CompanyFacts_Staging
WHERE accn NOT LIKE '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]'
   OR LEN(accn) <> 20;
SELECT COUNT(*) AS Whitespace_Count FROM dbo.Retail_CompanyFacts_Staging
WHERE DATALENGTH(Metric) <> DATALENGTH(TRIM(Metric));
