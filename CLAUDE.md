# DMV Graduate Retention — CLAUDE.md

_Last verified: 2026-03-03_

## Purpose

This project replicates state-level graduate retention rates from Conzelmann et al. (2023)
"Grads on the Go" using the publicly available ICPSR dataset, then extends the analysis to
compute a combined DC+MD+VA (DMV) retention rate.

The single R script (`dmv_retention.R`) reads locally downloaded `.dta` files, validates the
data structure, computes retention rates, and writes two CSV outputs.

## Dependencies

- **R** 4.1+
- **haven** -- read Stata `.dta` files (`read_dta()`)
- **dplyr** -- data manipulation

No other packages are used. Install with `install.packages(c("haven", "dplyr"))`.

## Data Sources

All data files are downloaded manually from ICPSR and stored in `data/` (excluded from git).

- `inst_geo` -- one row per institution x LinkedIn geography pair. Required columns:
  `unitid`, `li_geo_id`, `n_alumni`. The file may contain additional columns (e.g., `share`)
  but only these three are used. Approximately 2,600 institutions x up to 15 geos.
- `crosswalk` -- LinkedIn geography to CBSA to state mapping. Required columns:
  `li_geo_id`, `cbsa_code`, `state`. Approximately 278 rows.
- `inst_meta` -- institution metadata. Required columns: `unitid`, `inst_name`, `state`,
  `inst_type`.

See `README.md` for ICPSR download instructions and exact file paths.

## Script Structure

```
dmv_retention.R
  Section 1: CONFIG       -- user-configurable paths and constants
  Section 2: LIBRARIES    -- library() calls (haven, dplyr)
  Section 3: HELPERS      -- noRowNamesCSV(), validate_state_retention()
  Section 4: DATA LOADING -- load .dta files; check_file_exists(), check_cols_present()
  Section 5: STATE RETENTION -- state-level in-state retention + validation spot-check
  Section 6: DMV METRIC   -- combined DC+MD+VA retention rate
  Section 7: OUTPUT       -- write CSVs, print summary table
```

## Output Contracts

### `output/state_retention.csv`
| Column | Type | Description |
|--------|------|-------------|
| `state` | character | 2-letter state abbreviation or "DC" |
| `inst_type` | character | "4yr_public", "4yr_private_nonprofit", "2yr" |
| `n_institutions` | integer | Number of institutions contributing to rate |
| `retention_rate` | numeric | In-state retention rate (0–1) |
| `n_alumni_total` | integer | Total LinkedIn alumni across all geos |
| `n_alumni_in_state` | integer | Alumni in home-state geos |

### `output/dmv_retention_by_institution.csv`
| Column | Type | Description |
|--------|------|-------------|
| `unitid` | integer | IPEDS institution identifier |
| `inst_name` | character | Institution name |
| `state` | character | DC, MD, or VA |
| `inst_type` | character | "4yr_public", "4yr_private_nonprofit", "2yr" |
| `dmv_retention_rate` | numeric | Share of alumni in any DMV geo (0–1) |
| `n_alumni_total` | integer | Total LinkedIn alumni |
| `n_alumni_in_dmv` | integer | Alumni in DMV geos |

## Invariants

- Institution types are always one of exactly three strings: `"4yr_public"`,
  `"4yr_private_nonprofit"`, `"2yr"`. Stata labels are recoded in Section 5.
- Output CSV column order and names are fixed contracts (see tables above). Do not reorder.
- `data/` is never committed to git. All `.dta` files are local-only.
- The validation spot-check in Section 5 compares computed rates against published values
  from Conzelmann et al. (2023) Appendix Figure A4. It warns if the pass rate falls below
  `VALIDATION_MIN_PASS_RATE` (default 80%). The `PUBLISHED_RETENTION` data frame ships with
  placeholder `NA` values -- populate it with real values to enable validation.

## Known Gotchas

- **Top-15 cap:** ICPSR only includes the 15 most common alumni locations per institution.
  Institutions whose home metro falls outside the top 15 are excluded from the retention
  numerator (not counted as zero). A warning is logged for each such institution.
- **Multi-state metros:** LinkedIn geographies like "Greater Washington DC Area" span DC, MD,
  and VA. Any geo whose CBSA maps to any DMV state is counted as DMV-retained.
- **Retention formula:** numerator = alumni from institution i in target geography G;
  denominator = all alumni from institution i across all observed geos.
- **Institution types:** `"4yr_public"`, `"4yr_private_nonprofit"`, `"2yr"` -- must match
  exactly throughout script and in outputs. Recode mapping is in Section 5.
- **haven encoding:** The ICPSR .dta files use Stata 14+ format; encoding is auto-detected.
  If you encounter garbled text in string columns, check the Stata version of the source file.
- **Validation placeholders:** The `PUBLISHED_RETENTION` data frame in Section 5 ships with
  all `NA_real_` values. Validation is skipped until real values are filled in.
