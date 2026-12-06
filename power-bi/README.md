# Power BI implementation

`Retail_Financial_Analytics.pbix` contains the completed three-page report. The report imports from the local SQL Server database `RetailFinancialAnalytics`. Cached data is included; refresh requires a suitable source configuration. See the [reproduction guide](../docs/reproduction_guide.md).

`power-query/` contains the consolidated source extraction function, its combined query, and an optional CSV-backed final fact query for portability. These scripts support rebuilding or changing the data source; the supplied PBIX uses the SQL-backed model. `dax/` contains the complete 30-measure library and validation query. Each measure definition is separate; the library is not one executable DAX query.
