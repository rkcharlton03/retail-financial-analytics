# Reproduction guide

## Review without setup

1. Open the repository README and report previews.
2. Inspect `data/processed/retail_financials_annual.csv` (15 rows, 24 fields) and `validation/dax_expected_results.csv`.
3. Open `power-bi/Retail_Financial_Analytics.pbix` in a compatible Power BI Desktop release (the project used November 2026 Desktop). It is an Import-mode report with cached data; opening normally does not require refreshing the source. Do not refresh until you configure the data connection. Power BI Desktop is a Windows application.

## Rebuild the SQL dataset

Requirements: SQL Server 2017 or later (original project used SQL Server 2025), SSMS or `sqlcmd`, a dedicated project database, and sufficient rights to create tables and bulk-load the local CSV. Use a case-insensitive database collation consistent with the original project. SQL Server must be able to read the CSV path under its service identity; a file on the client machine is not necessarily visible on a remote SQL Server. The staged CSV is UTF-8 with LF line endings.

**Important:** the setup and transformation scripts replace the three named project tables. Do not run them in a shared/production database or against an existing copy you want to preserve. Use a separate SQL instance or backup first. The fixed snapshot checks intentionally reject a different data population. Use the [validation records](../validation/README.md) as the reference for the resulting dataset.

### Option A — SSMS

Open `sql/00_database_setup.sql`. Enable **Query → SQLCMD Mode**. At the very top of the open script (before `USE master`), add a temporary local variable definition, replacing the example with your actual absolute path:

```sql
:setvar StagingCsv "C:\Projects\retail-financial-analytics\data\staging\retail_companyfacts.csv"
```

Run the entire script. If bulk load fails due to permissions, move the CSV to a server-readable directory or use the original SSMS Import Flat File workflow with the same 14 text columns and NULLs for missing fields. Use the bounded types in the setup script if using the manual alternative. Do not change a failing validation to PASS.

Run each remaining script in the following order:

| File | Role | Expected evidence |
|---|---|---|
| 01_data_profiling.sql | Read-only schema and quality profiling | 75,665 observations, 941 metric tags |
| 02_duplicate_analysis.sql | Read-only repeated fact analysis | 24,450 groups |
| 03_data_cleaning.sql | Typed deduplicated table | 36,422 rows |
| 04_cleaned_data_validation.sql | Read-only cleaned-data checks | No duplicate keys; 10 known date exceptions |
| 05_metric_coverage.sql | Read-only duration/instant tag coverage | Metric availability inventory |
| 06_financial_standardization.sql | Annual fact table | 15 rows, 24 fields |
| 07_final_validation.sql | Structural validation | 11 PASS results |

### Option B — command line (PowerShell)

From the repository root, use your SQL instance name. This example uses Windows integrated authentication:

```powershell
$server = 'localhost'
$csv = (Resolve-Path 'data/staging/retail_companyfacts.csv').Path
sqlcmd -S $server -E -b -i 'sql/00_database_setup.sql' -v StagingCsv="$csv"
if ($LASTEXITCODE -ne 0) { throw 'Setup failed' }
Get-ChildItem sql -Filter '*.sql' | Where-Object Name -ne '00_database_setup.sql' | Sort-Object Name | ForEach-Object {
    sqlcmd -S $server -E -b -i $_.FullName
    if ($LASTEXITCODE -ne 0) { throw "Failed: $($_.Name)" }
}
```

Use your installation's appropriate trusted TLS certificate configuration if required. The original project uses local SQL Server, not a public remote database.

### Verify SQL output

Run:

```sql
USE RetailFinancialAnalytics;
SELECT * FROM dbo.Retail_Financials_Annual ORDER BY ticker, End_Date;
```

Export the 24 fields with headers to a CSV and compare to `data/processed/retail_financials_annual.csv` by ticker and date (row order may differ). Run the final validation script and verify all 11 checks. Use the reconciled 315 financial fields as the reference for the rebuilt output.

## Rebuild the staging CSV from raw JSON (optional)

The supplied staging CSV is the exact observation population, so you can skip this if your aim is to rebuild SQL. To use the reusable M extraction:

1. Create a new Power BI file (not the final report). In Power Query, create a Text parameter `ProjectRoot` equal to the absolute repository root path.
2. Create a blank query named `ExtractCompanyFacts`, open Advanced Editor and paste `power-bi/power-query/ExtractCompanyFacts.m`. The result is a function.
3. Create another blank query named `Retail_CompanyFacts`, paste `power-bi/power-query/Retail_CompanyFacts.m`, and apply. The combined table should contain 75,665 rows and 14 columns. Verify counts by ticker; the dynamic unit inventory should match the original source.
4. Export the full table using DAX Studio or another CSV export workflow. Keep header order, quoted text, UTF-8, normalized date representations and LF line endings for the supplied BULK INSERT command. The original staging CSV already meets these requirements.

Compare the newly extracted observations against the bundled staging CSV before replacing it.

## Refresh the Power BI report

### SQL-backed workflow (original)

Use `Home → Transform data → Data source settings → Change Source` (or edit the Source step) and point the report to your SQL Server instance and `RetailFinancialAnalytics`. Use your Windows/database credentials. The table name remains `dbo.Retail_Financials_Annual`. Refresh and verify that the fact has 15 rows and the dimension relationships remain active. Do not change the data model or measure names merely to change the source.

### Portable CSV-backed workflow (optional)

For reviewers who want refresh without SQL Server, a replacement M query is supplied at `power-bi/power-query/Fact_Financials_CSV.m`. On a **copy** of the PBIX, create a text parameter `ProjectRoot`, open the existing `Fact_Financials` query in Advanced Editor, replace its M expression with the supplied CSV query, and apply. Retain its query name and column names so dimension references and measure definitions remain valid. Confirm data types and relationships, refresh, and run DAX validation. This optional refresh path is supplied as reference code; it is not the data source of the included PBIX.

## Reproduce measure validation

Run `power-bi/dax/validate_measures.dax` in Power BI Desktop DAX Query View. The query should return 15 company-year rows with 32 columns (2 keys + 30 measures). Save the result as a UTF-8 comma-separated CSV with headers in `validation/dax_actual_results.csv` after preserving a private copy of the existing export. Keep the original headers; normalize table prefixes and brackets when comparing the actual and expected columns. Export underlying numeric values, not rounded display strings, where possible. Do not fabricate missing values; 2022 prior-year and YoY cells should be blank.

Compare the exported results against `validation/dax_expected_results.csv` in Excel or another tabular comparison tool. Match by company and reporting year, then by measure name, rather than relying on row or column order. Verify expected blanks as blanks (not zero) and compare numeric results using a small floating-point tolerance (absolute tolerance 1e-8 or relative tolerance 1e-9, whichever is larger). Review the full-precision export if rounded display formatting causes discrepancies. Preserve the actual export and update the validation detail and per-measure summary only after the comparisons are complete.

The December 6, 2026 Desktop export passed all 450 company-year comparisons (438 numeric and 12 expected blanks) using the tolerance above. The reference calculations and comparison results are in `validation/`. See [validation records](../validation/README.md) for details.

## Report quality assurance

Test each page with Walmart 2026 and Costco 2026; verify historical trends ignore slicers and peer charts/matrices follow only reporting year. Test 2022 prior-year blanks, Target 2023 negative FCF, the 2022 index of 100 for every retailer, and clicking charts/matrices without unintended cross-filtering. Check typography, footnotes, currency/ratio units and the absence of clipped visuals. Review the original imported source settings and PBIX metadata in Desktop before public sharing. If changing the report source, rerun the measure validation and interaction checks after refreshing.
