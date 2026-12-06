USE RetailFinancialAnalytics;
GO
DROP TABLE IF EXISTS #ValidationResults;

-- 1. Establish expected company-year combinations
WITH Companies AS (
    SELECT ticker
    FROM (VALUES ('WMT'), ('TGT'), ('COST')) AS c(ticker)
),

Reporting_Years AS (
    SELECT Reporting_Year
    FROM (VALUES (2022), (2023), (2024), (2025), (2026))
        AS y(Reporting_Year)
),

Expected_Periods AS (
    SELECT c.ticker, y.Reporting_Year
    FROM Companies AS c
    CROSS JOIN Reporting_Years AS y
),

-- 2. Retrieve previous fiscal period balances
Period_Comparison AS (
    SELECT
        *,

        LAG(End_Date) OVER (
            PARTITION BY ticker ORDER BY End_Date
        ) AS Previous_End_Date,

        LAG(Total_Assets) OVER (
            PARTITION BY ticker ORDER BY End_Date
        ) AS Previous_Assets,

        LAG(Parent_Equity) OVER (
            PARTITION BY ticker ORDER BY End_Date
        ) AS Previous_Equity,

        LAG(Inventory) OVER (
            PARTITION BY ticker ORDER BY End_Date
        ) AS Previous_Inventory

    FROM dbo.Retail_Financials_Annual
),

-- 3. Consolidate validation checks
Validation_Checks AS (

    SELECT
        'Total row count' AS Validation_Check,
        COUNT(*) AS Actual_Result,
        15 AS Expected_Result
    FROM dbo.Retail_Financials_Annual

    UNION ALL

    SELECT 'Total column count', COUNT(*), 24
    FROM sys.columns
    WHERE object_id = OBJECT_ID('dbo.Retail_Financials_Annual')

    UNION ALL

    SELECT 'Missing company-year combinations', COUNT(*), 0
    FROM Expected_Periods AS e
    WHERE NOT EXISTS (
        SELECT 1
        FROM dbo.Retail_Financials_Annual AS f
        WHERE f.ticker = e.ticker
            AND YEAR(f.End_Date) = e.Reporting_Year
    )

    UNION ALL

    SELECT 'Unexpected company-year combinations', COUNT(*), 0
    FROM dbo.Retail_Financials_Annual AS f
    WHERE NOT EXISTS (
        SELECT 1
        FROM Expected_Periods AS e
        WHERE e.ticker = f.ticker
            AND e.Reporting_Year = YEAR(f.End_Date)
    )

    UNION ALL

    SELECT 'Duplicate company-year combinations', COUNT(*), 0
    FROM (
        SELECT ticker, YEAR(End_Date) AS Reporting_Year
        FROM dbo.Retail_Financials_Annual
        GROUP BY ticker, YEAR(End_Date)
        HAVING COUNT(*) > 1
    ) AS d

    UNION ALL

    SELECT 'Rows containing NULL values', COUNT(*), 0
    FROM dbo.Retail_Financials_Annual
    WHERE ticker IS NULL
        OR Start_Date IS NULL
        OR End_Date IS NULL
        OR Revenue IS NULL
        OR COGS IS NULL
        OR Operating_Income IS NULL
        OR Net_Income IS NULL
        OR Basic_EPS IS NULL
        OR Diluted_EPS IS NULL
        OR Operating_Cash_Flow IS NULL
        OR Investing_Cash_Flow IS NULL
        OR Financing_Cash_Flow IS NULL
        OR Capital_Expenditures IS NULL
        OR Common_Dividends_Paid IS NULL
        OR Total_Assets IS NULL
        OR Current_Assets IS NULL
        OR Total_Liabilities IS NULL
        OR Current_Liabilities IS NULL
        OR Parent_Equity IS NULL
        OR Inventory IS NULL
        OR Cash IS NULL
        OR Beginning_Assets IS NULL
        OR Beginning_Equity IS NULL
        OR Beginning_Inventory IS NULL

    UNION ALL

    SELECT 'Invalid annual period lengths', COUNT(*), 0
    FROM dbo.Retail_Financials_Annual
    WHERE DATEDIFF(DAY, Start_Date, End_Date)
        NOT BETWEEN 350 AND 380

    UNION ALL

    SELECT 'Fiscal period continuity errors', COUNT(*), 0
    FROM Period_Comparison
    WHERE Previous_End_Date IS NOT NULL
        AND Start_Date <> DATEADD(DAY, 1, Previous_End_Date)

    UNION ALL

    SELECT 'Beginning balance discrepancies', COUNT(*), 0
    FROM Period_Comparison
    WHERE Previous_End_Date IS NOT NULL
        AND (
            Beginning_Assets <> Previous_Assets
            OR Beginning_Equity <> Previous_Equity
            OR Beginning_Inventory <> Previous_Inventory
        )

    UNION ALL

    SELECT 'Balance sheet inconsistencies', COUNT(*), 0
    FROM dbo.Retail_Financials_Annual
    WHERE Total_Assets < Current_Assets
        OR Total_Liabilities < Current_Liabilities
        OR Current_Assets < Inventory
        OR Current_Assets < Cash

    UNION ALL

    SELECT 'Unexpected CapEx or dividend signs', COUNT(*), 0
    FROM dbo.Retail_Financials_Annual
    WHERE Capital_Expenditures < 0
        OR Common_Dividends_Paid < 0
)

-- 4. Generate final validation report
SELECT
    Validation_Check,
    Actual_Result,
    Expected_Result,
    CASE
        WHEN Actual_Result = Expected_Result THEN 'PASS'
        ELSE 'FAIL'
    END AS Validation_Status
INTO #ValidationResults
FROM Validation_Checks;

SELECT * FROM #ValidationResults;
IF EXISTS (SELECT 1 FROM #ValidationResults WHERE Validation_Status = 'FAIL')
    THROW 50009, 'Annual dataset validation failed.', 1;
DROP TABLE #ValidationResults;