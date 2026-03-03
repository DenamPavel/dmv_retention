# DMV Graduate Retention — CLAUDE.md

_Last updated: 2026-03-03_

## Purpose

This project replicates state-level graduate retention rates from Conzelmann et al. (2023)
"Grads on the Go" using the publicly available ICPSR dataset, then extends the analysis to
compute a combined DC+MD+VA (DMV) retention rate.

The single R script (`dmv_retention.R`) reads locally downloaded `.dta` files, validates the
data structure, computes retention rates, and writes two CSV outputs.

## Data Sources

All data files are downloaded manually from ICPSR and stored in `data/` (excluded from git).

- `inst_geo` — one row per institution × LinkedIn geography pair; fields: `unitid`,
  `li_geo_id`, `n_alumni` (count), share. Approximately 2,600 institutions × up to 15 geos.
- `crosswalk` — LinkedIn geography → CBSA → state mapping; approximately 278 rows.
- `inst_meta` — institution metadata: `unitid`, institution name, state, institution type.

See `README.md` for ICPSR download instructions and exact file paths.

## Script Structure

```
dmv_retention.R
  Section 1: CONFIG       — all user-configurable paths and constants
  Section 2: LIBRARIES    — library() calls
  Section 3: HELPERS      — noRowNamesCSV() and validate_state_retention()
  Section 4: DATA LOADING — load and validate inst_geo, crosswalk, inst_meta
  Section 5: STATE RETENTION — compute state-level in-state retention rates
  Section 6: DMV METRIC   — compute combined DC+MD+VA retention rate
  Section 7: OUTPUT       — write CSVs, print summary table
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

## Known Gotchas

- **Top-15 cap:** ICPSR only includes the 15 most common alumni locations per institution.
  Institutions whose home metro falls outside the top 15 are excluded from the retention
  numerator (not counted as zero). A warning is logged for each such institution.
- **Multi-state metros:** LinkedIn geographies like "Greater Washington DC Area" span DC, MD,
  and VA. Any geo whose CBSA maps to any DMV state is counted as DMV-retained.
- **Retention formula:** numerator = alumni from institution i in target geography G;
  denominator = all alumni from institution i across all observed geos.
- **Institution types:** "4yr_public", "4yr_private_nonprofit", "2yr" — must match exactly
  throughout script and in outputs.
- **haven encoding:** The ICPSR .dta files use Stata 14+ format; encoding is auto-detected.
  If you encounter garbled text in string columns, check the Stata version of the source file.
