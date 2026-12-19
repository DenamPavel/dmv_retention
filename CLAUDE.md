# DMV Graduate Retention — CLAUDE.md

_Last verified: 2026-12-19_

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

Downloaded manually from openICPSR project 170381 V4 (https://doi.org/10.3886/E170381V4)
into `Project Data/` (gitignored; the data cannot be redistributed). Two files are used:

- `Project Data/Data/CollegeMarketShares_state.dta` (`inst_geo`) -- one row per institution x
  destination state, plus an `UNLOCATED` row. Used columns: `unitid`, `instnm`, `stabbr`,
  `geo_stabbr`, `geo_count_state`, `geo_count_state_adj`, `alum_uscount`.
- `Project Data/Data/InstitutionFile.dta` (`inst_meta`) -- institution metadata. Used columns:
  `unitid`, `instnm`, `stabbr`, `inst_iclevel`, `inst_control`, `pginstate`, `pginstate_adj`.

The crosswalk and substate files are not used.

## Script Structure

```
dmv_retention.R
  Section 1: CONFIG       -- user-configurable paths and constants
  Section 2: LIBRARIES    -- library() calls (haven, dplyr)
  Section 3: HELPERS      -- noRowNamesCSV(), validate_against_paper()
  Section 4: DATA LOADING -- load .dta files; check_file_exists(), check_cols_present()
  Section 5: STATE RETENTION -- state-level in-state retention + validation vs pginstate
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
| `n_alumni_in_state` | integer | Alumni in home state (unadjusted, paper's method) |
| `retention_rate_adj` | numeric | In-state rate using population-adjusted counts |
| `n_alumni_in_state_adj` | numeric | Alumni in home state, adjusted (fractional) |

### `output/dmv_retention_by_institution.csv`
| Column | Type | Description |
|--------|------|-------------|
| `unitid` | integer | IPEDS institution identifier |
| `inst_name` | character | Institution name |
| `state` | character | DC, MD, or VA |
| `inst_type` | character | "4yr_public", "4yr_private_nonprofit", "2yr" |
| `dmv_retention_rate` | numeric | Share of alumni in any DMV geo (0–1) |
| `n_alumni_total` | integer | Total LinkedIn alumni |
| `n_alumni_in_dmv` | integer | Alumni in DMV states (unadjusted) |
| `dmv_retention_rate_adj` | numeric | DMV rate using population-adjusted counts |
| `n_alumni_in_dmv_adj` | numeric | Alumni in DMV states, adjusted (fractional) |

## Invariants

- Institution types are always one of exactly three strings: `"4yr_public"`,
  `"4yr_private_nonprofit"`, `"2yr"`. Stata labels are recoded in Section 5.
- Output CSV column order and names are fixed contracts (see tables above); new columns go at
  the end. `tests/data-dependent-tests.sh` checks the exact headers. If you change outputs,
  update that test and the column tables in `README.md`.
- `Project Data/` is never committed.
- Section 5 validation compares each institution's in-state share with the paper's `pginstate`
  and `pginstate_adj` (percent, 0-100) and warns on any difference over
  `VALIDATION_TOLERANCE_PP`. As of 2026-12-19 all 2,600 institutions match exactly.
  This is internal consistency only (`pginstate` is derived from the same state file). The
  external check is `PUBLISHED_A4` (Appendix Figure A4, 101 state values): all match.

## Known Gotchas

- **Unadjusted counts follow the paper's metro rule (footnote 20):** each LinkedIn area goes to the state in its name, except that alumni in an institution's
  own or nearest metro count toward its home state even across state lines. For Georgetown
  (DC), VA count is 0; for George Mason (VA), DC count is 0. This is intended, not a bug.
  `_adj` counts split multi-state metros by 2010 population; DC in-state falls from 46.7% to
  4.4% under adjustment.
  Consequence: alumni of non-Washington-area MD/VA colleges living in the Washington area
  count as DC (UVA: DC 10,446 vs VA 9,766), so unadjusted MD/VA in-state rates understate
  in-state residence. The DMV-wide rate is unaffected.
- **Denominator:** `alum_uscount` includes US alumni with unresolved location; numerators
  exclude the `UNLOCATED` row, so unlocated alumni count as not retained.
- **Group rates are pooled** (sum of counts / sum of totals), not averages of institution rates.
- **Appendix Figure A4** prints integer state rates (truncated, not rounded) that `pdftotext` drops; Section 5 validates all 101 values, transcribed by hand from the rendered figure.
- **CSV encoding:** the `.csv` copies of the ICPSR files are latin-1; the script reads `.dta`.
- **Synthetic R tests** (`tests/ac1-4-*.R`, `tests/ac2-5-*.R`) re-implement warning logic
  inline rather than calling the script; `ac1-4` still models the old top-15 geo structure.
