# Dataset

The files under `raw/` are the unchanged SEC Company Facts JSON snapshot. `staging/retail_companyfacts.csv` contains the 75,665 original transformed observations with CSV quoting and line endings normalized. `processed/retail_financials_annual.csv` is the 15-row, 24-column exported annual financial table. These datasets are a fixed historical snapshot, not a live API feed. The [metric dictionary](../docs/financial_metric_dictionary.md) explains all fields. The [validation manifest](../validation/source_manifest.csv) records SHA-256 checksums.
