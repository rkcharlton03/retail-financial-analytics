USE RetailFinancialAnalytics;
GO

-- 1. Reconcile staging and cleaned row counts.
-- Expected: 75,665 staging; 36,422 cleaned; 39,243 excluded.
SELECT
    (SELECT COUNT(*) FROM dbo.Retail_CompanyFacts_Staging) AS Staging_Rows,
    (SELECT COUNT(*) FROM dbo.Retail_CompanyFacts_Cleaned) AS Cleaned_Rows,
    (SELECT COUNT(*) FROM dbo.Retail_CompanyFacts_Staging) -
    (SELECT COUNT(*) FROM dbo.Retail_CompanyFacts_Cleaned) AS Excluded_Rows;

-- 2. Verify company-level coverage.
-- Expected: COST 12,765; TGT 11,909; WMT 11,748.
SELECT ticker, COUNT(*) AS Total_Rows
FROM dbo.Retail_CompanyFacts_Cleaned
GROUP BY ticker
ORDER BY ticker;

-- 3. Verify the stored schema and numeric precision.
SELECT COLUMN_NAME, DATA_TYPE, NUMERIC_PRECISION, NUMERIC_SCALE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_NAME = 'Retail_CompanyFacts_Cleaned'
ORDER BY ORDINAL_POSITION;

-- 4. Validate uniqueness at the chosen observation grain.
-- Expected: zero rows.
SELECT ticker, metric, unit, Start_Date, End_Date,
    COUNT(*) AS Row_Count
FROM dbo.Retail_CompanyFacts_Cleaned
GROUP BY ticker, metric, unit, Start_Date, End_Date
HAVING COUNT(*) > 1;

-- 5. Check required fields for NULL values.
-- Expected: zero rows. Optional metadata and start dates may be NULL.
SELECT *
FROM dbo.Retail_CompanyFacts_Cleaned
WHERE ticker IS NULL
    OR metric IS NULL
    OR unit IS NULL
    OR End_Date IS NULL
    OR Reported_Value IS NULL
    OR Filing_Date IS NULL
    OR Accession_Number IS NULL;

-- 6. Investigate date consistency exceptions.
-- Expected: 10 rows (8 WMT and 2 TGT) in the current snapshot.
-- Preserve these records; exclude from historical analysis until verified.
SELECT ticker, metric, unit, Start_Date, End_Date, Filing_Date,
    Reported_Value, Filing_Type, Accession_Number
FROM dbo.Retail_CompanyFacts_Cleaned
WHERE Start_Date > End_Date
    OR Filing_Date < End_Date
ORDER BY ticker, metric;
