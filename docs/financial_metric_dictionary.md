# Financial metric dictionary

**Grain:** ticker + fiscal period-end date. All financial amounts use USD except EPS (USD/share); source values retain precision. Period dates are inclusive reporting dates as supplied by SEC Company Facts. Annual reporting year is the calendar year of the period end.

## Standardized SQL fields (24)

| Field | Unit / definition | XBRL source or derivation |
|---|---|---|
| ticker | Company identifier | WMT, TGT, COST |
| Start_Date | DATE | Annual NetIncomeLoss observation start |
| End_Date | DATE | Annual NetIncomeLoss observation end |
| Revenue | USD; total revenue | WMT: Revenues; TGT/COST: RevenueFromContractWithCustomerExcludingAssessedTax |
| COGS | USD; cost of revenue | WMT: CostOfRevenue; TGT/COST: CostOfGoodsAndServicesSold |
| Operating_Income | USD | OperatingIncomeLoss |
| Net_Income | USD; parent-attributable net income | NetIncomeLoss |
| Basic_EPS | USD/share | EarningsPerShareBasic |
| Diluted_EPS | USD/share | EarningsPerShareDiluted |
| Operating_Cash_Flow | USD | NetCashProvidedByUsedInOperatingActivities |
| Investing_Cash_Flow | USD; signed | NetCashProvidedByUsedInInvestingActivities |
| Financing_Cash_Flow | USD; signed | NetCashProvidedByUsedInFinancingActivities |
| Capital_Expenditures | USD; positive cash outflow | PaymentsToAcquirePropertyPlantAndEquipment |
| Common_Dividends_Paid | USD; positive cash outflow | PaymentsOfDividendsCommonStock |
| Total_Assets | USD; closing balance | Assets |
| Current_Assets | USD; closing balance | AssetsCurrent |
| Total_Liabilities | USD; closing balance | COST: Liabilities; TGT: LiabilitiesCurrent + LiabilitiesNoncurrent; WMT: Assets − StockholdersEquityIncludingPortionAttributableToNoncontrollingInterest − RedeemableNoncontrollingInterestEquityCarryingAmount |
| Current_Liabilities | USD; closing balance | LiabilitiesCurrent |
| Parent_Equity | USD; closing balance | StockholdersEquity |
| Inventory | USD; closing balance | InventoryNet |
| Cash | USD; closing balance | WMT/COST: CashAndCashEquivalentsAtCarryingValue; TGT: CashCashEquivalentsAndShortTermInvestments |
| Beginning_Assets | USD; opening balance | Assets on day before Start_Date |
| Beginning_Equity | USD; opening parent equity | StockholdersEquity on day before Start_Date |
| Beginning_Inventory | USD; opening balance | InventoryNet on day before Start_Date |

`Reporting_Year` is the additional integer column created in Power BI (`Date.Year([End_Date])`).

## DAX measure dictionary (30)

Exact definitions are in [`financial_measures.dax`](../power-bi/dax/financial_measures.dax). The notation below describes calculations at a company-year grain. Average balance = (opening + closing) / 2.

| Measure | Definition | Display |
|---|---|---|
| Total Revenue | Revenue | USD |
| Total COGS | COGS | USD |
| Gross Profit | Revenue − COGS | USD |
| Operating Income | Operating income | USD |
| Net Income | Parent-attributable net income | USD |
| Gross Margin | Gross profit / revenue | % |
| Operating Margin | Operating income / revenue | % |
| Net Profit Margin | Net income / revenue | % |
| Prior Year Revenue | Revenue in preceding reporting year | USD |
| Revenue YoY Growth | (Revenue − prior revenue) / prior revenue | % |
| Prior Year Net Income | Net income in preceding reporting year | USD |
| Net Income YoY Growth | (Net income − prior income) / prior income | % |
| Total Assets | Closing assets | USD |
| Total Liabilities | Closing liabilities | USD |
| Current Ratio | Current assets / current liabilities | x |
| Quick Ratio | (Current assets − inventory) / current liabilities; approximation | x |
| Working Capital | Current assets − current liabilities | USD |
| Liabilities to Assets | Total liabilities / total assets | % |
| ROA | Parent net income / average consolidated assets | % |
| ROE | Parent net income / average parent equity | % |
| Asset Turnover | Revenue / average assets | x |
| Inventory Turnover | COGS / average inventory | x |
| Days Inventory Outstanding | 365 / inventory turnover | days |
| Operating Cash Flow | Operating cash flow | USD |
| Capital Expenditures | Cash paid for PP&E, positive outflow | USD |
| Free Cash Flow | Operating cash flow − capital expenditures | USD |
| Free Cash Flow Margin | Free cash flow / revenue | % |
| Diluted EPS | Diluted EPS for one company and year | USD/share |
| Dividend Payout Ratio | Common cash dividends paid / parent net income | % |
| Indexed Revenue | Revenue / same company's 2022 revenue × 100 | index points |

Balances and average-balance ratios return blank if multiple reporting years are selected. EPS additionally requires a single company. Prior-year and indexed revenue measures require one reporting year; 2022 prior-year growth returns blank. Cross-company ratios use aggregate components where enabled, not a simple average. The comparison matrix suppresses totals where combined values would distract from peer benchmarking.

## Source metadata

The staging records preserve `ticker`, `metric`, `label`, `description`, `unit`, `start`, `end`, `val`, `accn`, `fy`, `fp`, `form`, `filed`, and `frame`. Cleaned records retain filing date and accession number. For field-level mappings including derived liabilities, see [`filing_provenance.csv`](../validation/filing_provenance.csv). The provenance uses one row per component retrieval; a single fact may support more than one analytical field.
