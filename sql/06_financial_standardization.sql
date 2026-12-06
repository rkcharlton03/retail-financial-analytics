USE RetailFinancialAnalytics;
GO
SET XACT_ABORT ON;
DROP TABLE IF EXISTS #Annual;

-- 1. Establish annual reporting periods
WITH Annual_Periods AS (
    SELECT DISTINCT
        ticker,
        Start_Date,
        End_Date
    FROM dbo.Retail_CompanyFacts_Cleaned
    WHERE metric = 'NetIncomeLoss'
        AND unit = 'USD'
        AND DATEDIFF(DAY, Start_Date, End_Date) BETWEEN 350 AND 380
        AND End_Date >= '2022-01-01'
        AND End_Date < '2027-01-01'
        AND Filing_Date >= End_Date
),

-- 2. Include opening balance sheet dates
Balance_Dates AS (
    SELECT ticker, End_Date
    FROM Annual_Periods

    UNION

    SELECT
        ticker,
        DATEADD(DAY, -1, MIN(Start_Date)) AS End_Date
    FROM Annual_Periods
    GROUP BY ticker
),

-- 3. Standardize duration financial metrics
Duration_Financials AS (
    SELECT
        c.ticker,
        c.Start_Date,
        c.End_Date,

        MAX(CASE WHEN
            (c.ticker = 'WMT' AND c.metric = 'Revenues')
            OR
            (c.ticker IN ('TGT', 'COST') AND c.metric =
                'RevenueFromContractWithCustomerExcludingAssessedTax')
            THEN c.Reported_Value END) AS Revenue,

        MAX(CASE WHEN
            (c.ticker = 'WMT' AND c.metric = 'CostOfRevenue')
            OR
            (c.ticker IN ('TGT', 'COST') AND c.metric =
                'CostOfGoodsAndServicesSold')
            THEN c.Reported_Value END) AS COGS,

        MAX(CASE WHEN c.metric = 'OperatingIncomeLoss'
            THEN c.Reported_Value END) AS Operating_Income,

        MAX(CASE WHEN c.metric = 'NetIncomeLoss'
            THEN c.Reported_Value END) AS Net_Income,

        MAX(CASE WHEN c.metric = 'EarningsPerShareBasic'
            THEN c.Reported_Value END) AS Basic_EPS,

        MAX(CASE WHEN c.metric = 'EarningsPerShareDiluted'
            THEN c.Reported_Value END) AS Diluted_EPS,

        MAX(CASE WHEN c.metric =
            'NetCashProvidedByUsedInOperatingActivities'
            THEN c.Reported_Value END) AS Operating_Cash_Flow,

        MAX(CASE WHEN c.metric =
            'NetCashProvidedByUsedInInvestingActivities'
            THEN c.Reported_Value END) AS Investing_Cash_Flow,

        MAX(CASE WHEN c.metric =
            'NetCashProvidedByUsedInFinancingActivities'
            THEN c.Reported_Value END) AS Financing_Cash_Flow,

        MAX(CASE WHEN c.metric =
            'PaymentsToAcquirePropertyPlantAndEquipment'
            THEN c.Reported_Value END) AS Capital_Expenditures,

        MAX(CASE WHEN c.metric = 'PaymentsOfDividendsCommonStock'
            THEN c.Reported_Value END) AS Common_Dividends_Paid

    FROM dbo.Retail_CompanyFacts_Cleaned AS c
    INNER JOIN Annual_Periods AS a
        ON c.ticker = a.ticker
        AND c.Start_Date = a.Start_Date
        AND c.End_Date = a.End_Date
    WHERE c.Filing_Date >= c.End_Date
        AND (
            (c.unit = 'USD' AND c.metric IN (
                'Revenues',
                'RevenueFromContractWithCustomerExcludingAssessedTax',
                'CostOfRevenue',
                'CostOfGoodsAndServicesSold',
                'OperatingIncomeLoss',
                'NetIncomeLoss',
                'NetCashProvidedByUsedInOperatingActivities',
                'NetCashProvidedByUsedInInvestingActivities',
                'NetCashProvidedByUsedInFinancingActivities',
                'PaymentsToAcquirePropertyPlantAndEquipment',
                'PaymentsOfDividendsCommonStock'
            ))
            OR
            (c.unit = 'USD/shares' AND c.metric IN (
                'EarningsPerShareBasic',
                'EarningsPerShareDiluted'
            ))
        )
    GROUP BY c.ticker, c.Start_Date, c.End_Date
),

-- 4. Standardize instant financial metrics
Balance_Sheet AS (
    SELECT
        c.ticker,
        c.End_Date,

        MAX(CASE WHEN c.metric = 'Assets'
            THEN c.Reported_Value END) AS Total_Assets,

        MAX(CASE WHEN c.metric = 'AssetsCurrent'
            THEN c.Reported_Value END) AS Current_Assets,

        MAX(CASE WHEN c.metric = 'Liabilities'
            THEN c.Reported_Value END) AS Reported_Liabilities,

        MAX(CASE WHEN c.metric = 'LiabilitiesCurrent'
            THEN c.Reported_Value END) AS Current_Liabilities,

        MAX(CASE WHEN c.metric = 'LiabilitiesNoncurrent'
            THEN c.Reported_Value END) AS Noncurrent_Liabilities,

        MAX(CASE WHEN c.metric = 'StockholdersEquity'
            THEN c.Reported_Value END) AS Parent_Equity,

        MAX(CASE WHEN c.metric =
            'StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest'
            THEN c.Reported_Value END) AS Consolidated_Equity,

        MAX(CASE WHEN c.metric =
            'RedeemableNoncontrollingInterestEquityCarryingAmount'
            THEN c.Reported_Value END) AS Redeemable_Interest,

        MAX(CASE WHEN c.metric = 'InventoryNet'
            THEN c.Reported_Value END) AS Inventory,

        MAX(CASE WHEN
            (c.ticker = 'TGT' AND c.metric =
                'CashCashEquivalentsAndShortTermInvestments')
            OR
            (c.ticker IN ('WMT', 'COST') AND c.metric =
                'CashAndCashEquivalentsAtCarryingValue')
            THEN c.Reported_Value END) AS Cash

    FROM dbo.Retail_CompanyFacts_Cleaned AS c
    INNER JOIN Balance_Dates AS b
        ON c.ticker = b.ticker
        AND c.End_Date = b.End_Date
    WHERE c.unit = 'USD'
        AND c.Start_Date IS NULL
        AND c.Filing_Date >= c.End_Date
    GROUP BY c.ticker, c.End_Date
),

-- 5. Combine standardized financial statements
Combined_Financials AS (
    SELECT
        a.ticker,
        a.Start_Date,
        a.End_Date,

        -- Income statement
        d.Revenue,
        d.COGS,
        d.Operating_Income,
        d.Net_Income,
        d.Basic_EPS,
        d.Diluted_EPS,

        -- Cash flow statement
        d.Operating_Cash_Flow,
        d.Investing_Cash_Flow,
        d.Financing_Cash_Flow,
        d.Capital_Expenditures,
        d.Common_Dividends_Paid,

        -- Ending balance sheet values
        b.Total_Assets,
        b.Current_Assets,

        CASE
            WHEN a.ticker = 'COST' THEN
                b.Reported_Liabilities
            WHEN a.ticker = 'TGT' THEN
                b.Current_Liabilities + b.Noncurrent_Liabilities
            WHEN a.ticker = 'WMT' THEN
                b.Total_Assets
                - b.Consolidated_Equity
                - b.Redeemable_Interest
        END AS Total_Liabilities,

        b.Current_Liabilities,
        b.Parent_Equity,
        b.Inventory,
        b.Cash,

        -- Beginning balance sheet values
        p.Total_Assets AS Beginning_Assets,
        p.Parent_Equity AS Beginning_Equity,
        p.Inventory AS Beginning_Inventory

    FROM Annual_Periods AS a

    LEFT JOIN Duration_Financials AS d
        ON a.ticker = d.ticker
        AND a.Start_Date = d.Start_Date
        AND a.End_Date = d.End_Date

    LEFT JOIN Balance_Sheet AS b
        ON a.ticker = b.ticker
        AND a.End_Date = b.End_Date

    LEFT JOIN Balance_Sheet AS p
        ON a.ticker = p.ticker
        AND DATEADD(DAY, -1, a.Start_Date) = p.End_Date
)

-- 6. Materialize and validate before replacing the published analytical table
SELECT *
INTO #Annual
FROM Combined_Financials;

IF (SELECT COUNT(*) FROM #Annual) <> 15
    THROW 50005, 'Unexpected annual row count.', 1;
IF EXISTS (SELECT 1 FROM #Annual WHERE ticker IS NULL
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
    OR Beginning_Inventory IS NULL)
    THROW 50006, 'Missing annual field; previous output retained.', 1;
IF EXISTS (SELECT ticker, YEAR(End_Date) FROM #Annual
           GROUP BY ticker, YEAR(End_Date) HAVING COUNT(*) <> 1)
    THROW 50007, 'Duplicate company-year; previous output retained.', 1;
IF EXISTS (SELECT 1 FROM #Annual WHERE ticker NOT IN ('WMT','TGT','COST')
           OR YEAR(End_Date) NOT BETWEEN 2022 AND 2026)
    THROW 50008, 'Unexpected company or period.', 1;
BEGIN TRY
    BEGIN TRANSACTION;
    DROP TABLE IF EXISTS dbo.Retail_Financials_Annual;
    SELECT * INTO dbo.Retail_Financials_Annual FROM #Annual;
    CREATE UNIQUE NONCLUSTERED INDEX UX_Retail_Annual_CompanyPeriod
        ON dbo.Retail_Financials_Annual(ticker, End_Date);
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
DROP TABLE #Annual;
