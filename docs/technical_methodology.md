# Technical methodology

## 1. Objective and grain

Compare annual financial performance across Walmart (WMT), Target (TGT) and Costco (COST) for reporting years 2022–2026. The analytical table contains one row per ticker and fiscal period-end date: 15 rows, 24 columns, including 21 financial fields. Monetary totals remain in USD; EPS is USD/share. Reporting year is derived from `End_Date` in Power Query.

## 2. Source acquisition and transformation

The original acquisition record identifies SEC EDGAR XBRL Company Facts JSON files downloaded November 30, 2026. CIKs: WMT 0000104169, TGT 0000027419, COST 0000909832. Original JSON files are preserved unchanged under `data/raw/`; the snapshot manifest records checksums. Only `facts.us-gaap` is used; this excludes custom tags and other taxonomies. The original Power Query extraction flattened metric records, units and observation lists into 14 fields. DAX Studio exported the combined Power BI table to CSV; SQL Server Management Studio imported it into a text-based staging table.

The reusable M function in `power-bi/power-query/ExtractCompanyFacts.m` accepts a file path and ticker and enumerates the available units. The staging CSV contains the original extracted observations, with normalized quoting and LF line endings. Its key, value and filing records match the JSON snapshot.

## 3. Data quality and cleaning

| Item | Result |
|---|---:|
| Staging records | 75,665 |
| WMT / TGT / COST | 25,332 / 25,506 / 24,827 |
| Distinct metric tags | 941 |
| Repeated observation key groups | 24,450 |
| Cleaned observations | 36,422 |
| Superseded or repeated observations removed | 39,243 |
| Conflicting numeric values on the same filing date within an observation key | 0 |
| Date consistency exceptions retained | 10 |

An observation key consists of ticker, metric, unit, start date and end date. Blank start dates represent instant facts, not missing required duration information. Dates are cast to DATE, values to DECIMAL(28,8), and fiscal year to INT. `ROW_NUMBER()` partitions by the normalized observation key and orders by filing date descending, then accession number descending. The most recently reported observation is retained. Equal same-date values may have different metadata; this is not a point-in-time dataset. Optional filing and frame metadata may be missing. The original staging table is retained separately. Ten observations have filing dates before the observation end or other date-consistency issues; historical extraction filters on filing date >= end date, and annual period duration is constrained.

The rebuild scripts use temporary tables and transactions to replace the project tables, enforce expected row counts, and add unique indexes on observation and period keys. These scripts are designed for the supplied snapshot. The [validation records](../validation/README.md) document the original pipeline results and the published snapshot.

## 4. Financial standardization

- `Annual_Periods`: select distinct USD `NetIncomeLoss` periods with a start-to-end date difference of 350–380 days, ends from 2022-01-01 through 2026-12-31, and filing date >= end date. This distinguishes annual-duration facts from quarterly facts, rather than assuming filing type determines the observation duration.
- `Balance_Dates`: UNION annual closing dates with the day before each company's earliest annual start date. The extra date retrieves opening assets, equity and inventory for the first period. This respects 52/53-week fiscal calendars.
- `Duration_Financials` and `Balance_Sheet`: join cleaned facts on ticker and exact observation dates. Filter by USD or USD/shares for EPS. Conditional aggregation (`MAX(CASE WHEN ... THEN Reported_Value END)`) pivots matching tags into columns; MAX is not used to choose a larger conflicting financial amount.
- `Combined_Financials`: left joins duration metrics, ending balance sheet and opening balance sheet. Nulls are exposed instead of silently dropping periods. Company-specific mappings resolve revenue, COGS, cash and total liabilities. See the [metric dictionary](financial_metric_dictionary.md).

Total liabilities are direct for Costco, the sum of current and noncurrent liabilities for Target, and assets less consolidated permanent equity and redeemable noncontrolling interest for Walmart. This avoids counting Walmart's redeemable interest as a liability. The parent equity measure is intentionally distinct from consolidated equity. Missing liability components are not assumed to be zero.

The standardized snapshot includes all three companies in each of the five years, no missing cells and 12 adjacent fiscal-period transitions. Opening assets, equity and inventory agree with the previous closing balances across all 12 transitions. The original SQL final checks passed 11/11; the separate offline audit reconstructs all 315 financial field values from raw facts. Provenance records 330 component retrievals (315 output fields plus 5 extra Target liability components and 10 extra Walmart liability components). Every component has an exact matching 10-K or 10-K/A fact with the same tag, unit and observation dates in the bundled data; selected later 10-Q/proxy observations also match annual-filing facts. Filing index links are constructed from CIK and accession numbers. Reconciliation is at the Company Facts observation level.

## 5. Power BI semantic model

`Fact_Financials` is imported from `dbo.Retail_Financials_Annual`; Power Query derives `Reporting_Year` as the year of `End_Date`. The fact contains 15 rows and 25 columns. `Dim_Company` (three tickers, company names) and `Dim_Year` (five years) have active one-to-many single-direction relationships into the fact, keyed by ticker and reporting year. `_Financial_Measures` is a disconnected organizational table containing 30 measures. The [DAX definitions](../power-bi/dax/financial_measures.dax) and [validation query](../power-bi/dax/validate_measures.dax) are separate reference files.

DAX measures use filter context: prior year removes only the year filter; balance and average-balance measures require one reporting year; diluted EPS also requires one company. `DIVIDE` handles blank/zero denominators. Aggregate margins are ratios of aggregate components. Monetary card formatting scales display values to billions without changing underlying amounts. Indexed Revenue uses company-specific 2022 revenue as a fixed base of 100. The 2022 YoY measures are blank because 2021 income statement flows are outside scope. Opening 2021 balance sheet observations are included only to support average balances.

## 6. Report interaction design

Three 1920 x 1080 pages use consistent company colors and layouts. Company/year slicers filter KPI cards; historical trends retain all companies and years; peer comparison visuals retain all companies and follow the year selector. Outgoing interactions between charts/matrices are disabled to avoid conflicting filter context. The PBIX contains all three report pages. The December 6, 2026 PDF export was visually checked: all pages show Walmart and 2026, peer comparisons and historical trends retain all retailers, visible KPI and table values agree with the validated results at display precision, and the quick-ratio footnote is readable. Live interactions should be rechecked in Desktop after any modifications.

## 7. Limitations

- Period-end years are not identical calendar windows or company fiscal-year labels. Target's January 2026 closing period is its fiscal 2025; Costco closes in August/September, while Walmart generally closes in January.
- Revenue mappings include company-specific presentation, including Costco membership revenue and Walmart other revenue. Cost classification can affect gross margin and turnover comparisons.
- Target cash is mapped using the cash/cash equivalents/short-term investments tag; definitions may differ from peers.
- Quick ratio excludes inventory but does not separately exclude prepayments or other non-quick current assets. Negative working capital alone is not evidence of financial distress in retail.
- ROA pairs parent-attributable income with consolidated assets; ROE uses parent-attributable income and parent equity. DIO uses a 365-day convention even for 52/53-week years.
- Total liabilities are not interest-bearing debt. Interest-bearing debt and dividends per share are outside the scope of this analysis. Cash CapEx and common dividends paid are positive outflow amounts; investing and financing cash flows retain reported signs.
- EPS can be affected by splits and share count changes; cross-company EPS levels are not a direct profitability ranking. Dividend payout may include special dividends and reflects paid rather than declared amounts.
- Financial values are as reported in the fixed source snapshot, not as known at historical investment decision dates. No market prices, valuation model, or causal conclusions are included.

## 8. Validation evidence

`validation/sql_validation.csv` records results from the original SQL implementation; `validation/dax_actual_results.csv` records the complete Power BI Desktop result supplied on December 6, 2026. A separate offline audit checked the source and processed data, recomputed the 30 measure benchmarks, and compared them to recorded actuals. All 450 company-year comparisons passed, including 15 Indexed Revenue results and 12 expected blanks. The comparison used absolute tolerance 1e-8 or relative tolerance 1e-9, whichever is larger. The offline calculations used the bundled financial data as their input, independently of the SQL and DAX engines. See [validation records](../validation/README.md) for the evidence and test coverage.
