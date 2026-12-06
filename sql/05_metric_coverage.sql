USE RetailFinancialAnalytics;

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

Duration_Metrics AS (
    SELECT
        c.ticker,
        c.metric,
        c.unit,
        c.End_Date,
        'Duration' AS Metric_Type
    FROM dbo.Retail_CompanyFacts_Cleaned AS c
    INNER JOIN Annual_Periods AS a
        ON c.ticker = a.ticker
        AND c.Start_Date = a.Start_Date
        AND c.End_Date = a.End_Date
    WHERE c.Filing_Date >= c.End_Date
        AND c.unit IN ('USD', 'USD/shares')
        AND (
            c.metric IN (
                'Revenues',
                'RevenueFromContractWithCustomerExcludingAssessedTax',
                'CostOfRevenue',
                'CostOfGoodsAndServicesSold',
                'OperatingIncomeLoss',
                'NetIncomeLoss'
            )
            OR c.metric LIKE '%NetCash%OperatingActivities%'
            OR c.metric LIKE '%NetCash%InvestingActivities%'
            OR c.metric LIKE '%NetCash%FinancingActivities%'
            OR c.metric LIKE '%PaymentsToAcquire%Property%Plant%Equipment%'
            OR c.metric LIKE '%PaymentsToAcquire%ProductiveAssets%'
            OR c.metric LIKE '%CapitalExpenditure%'
            OR c.metric LIKE '%EarningsPerShare%'
            OR c.metric LIKE '%DividendsPerShare%'
            OR c.metric LIKE '%PaymentsOfDividends%'
        )
),

Instant_Metrics AS (
    SELECT
        c.ticker,
        c.metric,
        c.unit,
        c.End_Date,
        'Instant' AS Metric_Type
    FROM dbo.Retail_CompanyFacts_Cleaned AS c
    INNER JOIN Balance_Dates AS b
        ON c.ticker = b.ticker
        AND c.End_Date = b.End_Date
    WHERE c.Start_Date IS NULL
        AND c.unit = 'USD'
        AND c.Filing_Date >= c.End_Date
        AND (
            c.metric IN (
                'Assets',
                'AssetsCurrent',
                'Liabilities',
                'LiabilitiesCurrent',
                'LiabilitiesNoncurrent',
                'LiabilitiesAndStockholdersEquity',
                'StockholdersEquity',
                'StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest',
                'InventoryNet',
                'CashAndCashEquivalentsAtCarryingValue',
                'CashCashEquivalentsAndShortTermInvestments'
            )
            OR c.metric LIKE '%RedeemableNoncontrolling%'
            OR c.metric LIKE '%Debt%'
            OR c.metric LIKE '%Borrowing%'
            OR c.metric LIKE '%CommercialPaper%'
            OR c.metric LIKE '%LeaseLiabilit%'
        )
),

All_Metrics AS (
    SELECT * FROM Duration_Metrics

    UNION ALL

    SELECT * FROM Instant_Metrics
)

SELECT
    Metric_Type,
    metric,
    unit,
    COUNT(CASE WHEN ticker = 'WMT' THEN 1 END) AS WMT_Count,
    COUNT(CASE WHEN ticker = 'TGT' THEN 1 END) AS TGT_Count,
    COUNT(CASE WHEN ticker = 'COST' THEN 1 END) AS COST_Count
FROM All_Metrics
GROUP BY Metric_Type, metric, unit
ORDER BY Metric_Type, metric, unit;