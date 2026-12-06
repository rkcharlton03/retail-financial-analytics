USE RetailFinancialAnalytics;
GO
SET XACT_ABORT ON;
DROP TABLE IF EXISTS #Cleaned;

WITH Ranked_Facts AS (
    SELECT *,
        ROW_NUMBER() OVER (
            PARTITION BY ticker, metric, unit,
                CAST(NULLIF([start], '') AS DATE),
                CAST([end] AS DATE)
            ORDER BY CAST(filed AS DATE) DESC, accn DESC
        ) AS Row_Num
    FROM dbo.Retail_CompanyFacts_Staging
)

SELECT
    ticker,
    metric,
    label,
    description,
    unit,
    CAST(NULLIF([start], '') AS DATE) AS Start_Date,
    CAST([end] AS DATE) AS End_Date,
    CAST(val AS DECIMAL(28,8)) AS Reported_Value,
    accn AS Accession_Number,
    CAST(NULLIF(fy, '') AS INT) AS Fiscal_Year,
    fp AS Fiscal_Period,
    form AS Filing_Type,
    CAST(filed AS DATE) AS Filing_Date,
    frame
INTO #Cleaned
FROM Ranked_Facts
WHERE Row_Num = 1;

IF (SELECT COUNT(*) FROM #Cleaned) <> 36422
    THROW 50003, 'Unexpected cleaned row count for bundled snapshot.', 1;
IF EXISTS (SELECT 1 FROM #Cleaned WHERE ticker IS NULL OR metric IS NULL OR unit IS NULL
           OR End_Date IS NULL OR Reported_Value IS NULL OR Filing_Date IS NULL OR Accession_Number IS NULL)
    THROW 50004, 'Required cleaned fact is missing.', 1;
BEGIN TRY
    BEGIN TRANSACTION;
    DROP TABLE IF EXISTS dbo.Retail_CompanyFacts_Cleaned;
    SELECT * INTO dbo.Retail_CompanyFacts_Cleaned FROM #Cleaned;
    CREATE UNIQUE NONCLUSTERED INDEX UX_Retail_Cleaned_Observation
        ON dbo.Retail_CompanyFacts_Cleaned(ticker, metric, unit, Start_Date, End_Date);
    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
DROP TABLE #Cleaned;
