# Validation evidence

| File | Meaning |
|---|---|
| `snapshot_checks.csv` | Offline source and output checks recorded during independent audit |
| `metric_coverage.csv` | Recorded original SQL candidate-tag coverage inventory |
| `sql_validation.csv` | Recorded original 11 structural SQL checks, headers restored |
| `source_reconciliation.csv` | All 315 annual field values reconstructed from the raw source snapshot |
| `filing_provenance.csv` | All 330 source-component retrievals, selected filing IDs, matching annual-filing fact and archive links |
| `dax_expected_results.csv` | Independent calculations of all 30 measures for 15 company-years |
| `dax_actual_results.csv` | Complete 30-measure Power BI Desktop result supplied on December 6, 2026 |
| `dax_validation_report.csv` | Per-measure actual vs expected checks; all 30 measures passed |
| `dax_validation_detail.csv` | Individual company/year/measure comparison with status |
| `source_manifest.csv` | SHA-256 fingerprints of bundled input and output data files |

## Results and coverage

The annual dataset matched all 315 financial-field reference values. The 330 component retrievals comprise 300 selected 10-K, 20 10-Q and 10 DEF 14A facts, including repeated use of individual facts. Each has an equal 10-K/10-K/A fact in the bundled JSON. The reconciliation uses the fixed SEC Company Facts snapshot rather than a separate face-statement audit.

The original SQL implementation passed all 11 structural checks. The December 6, 2026 Power BI Desktop export passed all 450 company-year measure comparisons: 438 numeric values and 12 expected blanks. The supplied PDF was reviewed against the validated results at display precision.

## Test coverage

The SQL results document the original pipeline and the published dataset. The portable rebuild scripts are supplied separately as reproduction tools; the optional CSV query is a reference alternative to the SQL-backed PBIX. Source comparisons use the bundled SEC facts. Report review covers the exported PDF, and DAX comparisons use the Desktop query output.

To repeat the checks, follow the [reproduction guide](../docs/reproduction_guide.md). Match exported DAX results by company, year and measure, preserving expected blanks and using the documented numeric tolerance. Update the evidence files only after verifying the new results.
