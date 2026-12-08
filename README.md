# Retail Financial Analytics

**Walmart · Target · Costco | 2022–2026**

A SQL + Power BI analytics project comparing three major U.S. retailers on growth, profitability, and financial efficiency. This portfolio project demonstrates the ability to extract, clean, and validate real-world financial data; write non-trivial SQL; and visualize the results in an interactive Power BI dashboard. 

The dataset covers **Walmart, Target, and Costco.** Since these retailors are in the same sector, the financial metrics used in this project are meaningful when compared side by side. These retailers were chosen to discover the results of their different models within the same industry.  

**Tools:** SQL Server, T-SQL, Power Query (M), Power BI, DAX and SEC EDGAR.

| Source observations | Cleaned observations | Company-years | DAX measures |
|:---:|:---:|:---:|:---:|
| 75,665 | 36,422 | 15 | 30 |

## Dashboard

[View the three-page report (PDF)](reports/Retail_Financial_Analytics_Report.pdf) · [Download the Power BI file](power-bi/Retail_Financial_Analytics.pbix)

![Executive Overview — Walmart, 2026](assets/executive_overview.png)

- **Executive Overview:** revenue, earnings, growth and free cash flow.
- **[Profitability & Growth](assets/profitability_and_growth.png):** indexed revenue trends, margins and returns.
- **[Financial Health & Efficiency](assets/financial_health_and_efficiency.png):** liquidity, working capital, turnover and cash flow.

## Key findings

| 2026 reporting period | Walmart | Target | Costco |
|---|---:|---:|---:|
| Revenue | $713.16B | $104.78B | $303.15B |
| Revenue YoY growth | 4.73% | -1.68% | 10.14% |
| Revenue change since 2022 | 24.51% | -1.16% | 33.58% |
| Operating margin | 4.18% | 4.88% | 3.85% |
| Return on equity | 22.97% | 24.03% | 28.40% |
| Inventory turnover | 9.29x | 6.03x | 14.12x |
| Free cash flow | $14.92B | $2.84B | $9.38B |

- **Costco:** strongest relative revenue growth and highest 2026 inventory turnover and ROE among the three retailers.
- **Walmart:** largest revenue and free cash flow; operating income recovered from its 2023 low.
- **Target:** revenue contracted in three successive reporting years after 2023; slower inventory turnover and declining earnings warrant further analysis.

See the [financial findings](docs/financial_findings.md) for supporting data, implications and limitations.

## Data architecture

```mermaid
flowchart LR
    A[SEC Company Facts JSON] --> B[Power Query M]
    B --> C[Staging CSV]
    C --> D[SQL Server staging]
    D --> E[Typed and deduplicated facts]
    E --> F[Annual financial standardization]
    F --> G[Power BI star schema]
    G --> H[30 DAX measures and 3 report pages]
```

![Power BI model diagram](assets/data_model.png)

Company and year dimensions filter a single fact table. Financial measures preserve filter context, avoid adding balances across years and align duration observations with fiscal year-end balances. Opening balances are retained for return and turnover ratios.

## Testing and validation

The published financial dataset and report measures were tested against source records and separately calculated reference values. Results are included in the repository.

| Test | Result | Evidence |
|---|---|---|
| Source and staging consistency | 75,665 observations; no key/value/filing differences | [Snapshot checks](validation/snapshot_checks.csv) |
| SQL structural checks (original pipeline) | 11/11 passed | [SQL results](validation/sql_validation.csv) |
| Annual financial field reconciliation | 315/315 matched | [Source reconciliation](validation/source_reconciliation.csv) |
| Filing-level traceability | 330/330 component retrievals matched annual-filing facts | [Filing provenance](validation/filing_provenance.csv) |
| DAX measure validation | 450/450 passed (30 measures across 15 company-years) | [Measure results](validation/dax_validation_report.csv) |
| Report export review | All three pages reviewed | [Report PDF](reports/Retail_Financial_Analytics_Report.pdf) |

The DAX comparison includes 438 numeric results and 12 expected blanks. The [validation records](validation/README.md) describe the data, test methods and evidence behind these results.

## Repository map

| Directory | Contents |
|---|---|
| [`data/`](data/) | Original SEC JSON, staging CSV and standardized annual dataset |
| [`sql/`](sql/) | Database initialization, profiling, cleaning, metric coverage, annual transformation and validation |
| [`power-bi/`](power-bi/) | Interactive report, reusable Power Query scripts and DAX definitions |
| [`validation/`](validation/) | Structural checks, source provenance, and independent KPI comparisons |
| [`docs/`](docs/) | Technical methodology, metric dictionary, findings and reproduction instructions |
| [`assets/`](assets/) | Three report previews and model diagram |
| [`reports/`](reports/) | Native three-page PDF export |

## Run or review the project

The [PDF](reports/Retail_Financial_Analytics_Report.pdf) and [annual dataset](data/processed/retail_financials_annual.csv) can be reviewed without installing anything. To explore the interactive report, open the PBIX in Power BI Desktop. It includes imported data. To rebuild or refresh the dataset, follow the [reproduction guide](docs/reproduction_guide.md).

## Sources and methodology notes

SEC EDGAR XBRL Company Facts API ([Walmart](https://data.sec.gov/api/xbrl/companyfacts/CIK0000104169.json), [Target](https://data.sec.gov/api/xbrl/companyfacts/CIK0000027419.json), [Costco](https://data.sec.gov/api/xbrl/companyfacts/CIK0000909832.json)). The bundled files are the fixed project snapshot acquired November 30, 2026, as recorded in the original acquisition notes.

Reporting years are calendar years of fiscal period ends, not necessarily company fiscal-year labels; reporting windows differ. The latest-reported observation policy may incorporate later revisions, so this is not a point-in-time investment backtest. Gross margin comparisons are affected by accounting classifications; quick ratio is an approximation. See [technical methodology](docs/technical_methodology.md) and [metric dictionary](docs/financial_metric_dictionary.md) for detailed definitions.

The project is intended for financial benchmarking, not investment recommendations.
