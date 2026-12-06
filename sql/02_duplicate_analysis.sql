/* Retail Financial Analytics — preliminary duplicate analysis
   Staging columns are text; revalidate using normalized types before cleaning.
   Read-only; does not delete or modify observations. */
USE RetailFinancialAnalytics;
GO

-- 1. Repeated observation groups (expected: 24,450 groups).
SELECT Ticker, Metric, Unit, [start], [end], COUNT(*) AS Row_Count
FROM dbo.Retail_CompanyFacts_Staging
GROUP BY Ticker, Metric, Unit, [start], [end]
HAVING COUNT(*) > 1 ORDER BY Row_Count DESC;

-- 2. Repeated identical cash balance example (expected: 11 rows).
SELECT Ticker, Metric, Unit, [start], [end], val, accn, form, filed, frame
FROM dbo.Retail_CompanyFacts_Staging
WHERE Ticker = 'WMT' AND Metric = 'CashAndCashEquivalentsAtCarryingValue'
  AND Unit = 'USD' AND [start] IS NULL AND CAST([end] AS date) = '20120131'
ORDER BY CAST(filed AS date), accn;

-- 3. Groups with different stored values (expected: 1,594 groups).
SELECT Ticker, Metric, Unit, [start], [end], COUNT(*) AS Row_Count,
       COUNT(DISTINCT val) AS Distinct_Values
FROM dbo.Retail_CompanyFacts_Staging
GROUP BY Ticker, Metric, Unit, [start], [end]
HAVING COUNT(DISTINCT val) > 1 ORDER BY Distinct_Values DESC;

-- 4. Case study: Walmart cost of revenue (expected: 5 rows, 3 values).
SELECT Ticker, Metric, Unit, [start], [end], val, accn, form, filed, frame
FROM dbo.Retail_CompanyFacts_Staging
WHERE Ticker = 'WMT' AND Metric = 'CostOfRevenue' AND Unit = 'USD'
  AND CAST([start] AS date) = '20120501' AND CAST([end] AS date) = '20120731'
ORDER BY CAST(filed AS date), accn;

-- 5. Differing values on the same stored filing date (expected: 0 groups).
SELECT Ticker, Metric, Unit, [start], [end], filed, COUNT(*) AS Row_Count,
       COUNT(DISTINCT val) AS Distinct_Values
FROM dbo.Retail_CompanyFacts_Staging
GROUP BY Ticker, Metric, Unit, [start], [end], filed
HAVING COUNT(DISTINCT val) > 1 ORDER BY Distinct_Values DESC;
