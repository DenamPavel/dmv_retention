# Human Test Plan: DMV Graduate Retention

_Generated from implementation plan: `docs/implementation-plans/2026-03-02-dmv-retention/`_

## Prerequisites

- R 4.0+ installed with packages `haven` and `dplyr`
- ICPSR data downloaded from https://www.icpsr.umich.edu/web/ICPSR/studies/38762 and placed in `dmv-retention/data/`
- File paths updated in `dmv_retention.R` SECTION 1 (CONFIG) to point to the actual `.dta` filenames
- Access to Conzelmann et al. (2023) paper: https://doi.org/10.1002/pam.22524
- All automated tests passing: `bash dmv-retention/tests/run-all-tests.sh`

## Phase 1: Data Loading and Error Handling

| Step | Action | Expected |
|------|--------|----------|
| 1.1 | Open a terminal. Run `cd dmv-retention && Rscript dmv_retention.R 2>&1` with correct CONFIG paths pointing to real ICPSR data files. | Script runs to completion. Console prints "--- Loading ICPSR data files ---" followed by row/column counts for inst_geo, crosswalk, and inst_meta. No "file not found at" errors. Exit code is 0. |
| 1.2 | Inspect the console output for "Data loading complete". Confirm row counts are plausible: inst_geo (10,000-50,000 rows), crosswalk (200-500 rows), inst_meta (1,000-5,000 rows). | All three files load with row counts within expected ranges. No out-of-range warnings appear. |
| 1.3 | Temporarily edit `dmv_retention.R` line 9 to `ICPSR_INST_GEO_PATH <- "data/NONEXISTENT.dta"`. Run `Rscript dmv_retention.R 2>&1; echo "Exit: $?"`. | Output contains "inst_geo file not found at: data/NONEXISTENT.dta" and instructions referencing ICPSR/README/download. Exit code is non-zero. Restore the original path after testing. |

## Phase 2: State Retention Computation

| Step | Action | Expected |
|------|--------|----------|
| 2.1 | After a successful full run, open `output/state_retention.csv`. Count unique values in the `state` column. | Exactly 51 unique state codes (50 states + DC). |
| 2.2 | In the same CSV, count unique values in the `inst_type` column. | Exactly 3 values: `2yr`, `4yr_private_nonprofit`, `4yr_public`. |
| 2.3 | Spot-check 3 large states (e.g., CA, TX, NY) for `4yr_public`. Confirm `retention_rate` is between 0 and 1, `n_institutions` is a plausible positive integer, and `n_alumni_total` > `n_alumni_in_state`. | All values are numeric and within plausible ranges. Retention rates for large states are typically 0.40-0.85. No NaN or blank values for these states. |
| 2.4 | Check console output for the "home-state geography" warning. If it appears, note which institutions are listed. If it does not appear, this means all institutions in the real data have their home state in their top-15 LinkedIn geos. | Either a warning listing specific institutions with no home-state geo, or no warning (both are acceptable). If a warning appears, verify the listed institutions make sense (e.g., small or specialized institutions). |

## Phase 3: DMV Combined Metric

| Step | Action | Expected |
|------|--------|----------|
| 3.1 | In console output, find the line matching "DMV overall retention rate: XX.X% (N institutions, N total alumni)". | A single line with a percentage between 0.0% and 100.0%, a positive institution count, and a positive total alumni count. |
| 3.2 | In the "Combined DMV rate by institution type" section, confirm all three institution types appear with percentages. | Three rows: `4yr_public`, `4yr_private_nonprofit`, `2yr`, each with a percentage and institution count. |
| 3.3 | Open `output/dmv_retention_by_institution.csv`. Verify the header row is exactly `unitid,inst_name,state,inst_type,dmv_retention_rate,n_alumni_total,n_alumni_in_dmv`. | Header matches exactly. No row-number column. First data column is a numeric unitid. |
| 3.4 | In `dmv_retention_by_institution.csv`, extract unique values from the `state` column. | Only DC, MD, and/or VA appear. No other states. |
| 3.5 | Pick a well-known DMV institution (e.g., Georgetown University or University of Maryland). Verify its `dmv_retention_rate` is between 0 and 1 and `n_alumni_in_dmv` <= `n_alumni_total`. | Values are numeric, within valid ranges, and the DMV retention rate is plausible (likely 0.30-0.80 for a major DMV institution). |

## Phase 4: Output Formatting

| Step | Action | Expected |
|------|--------|----------|
| 4.1 | Open `output/state_retention.csv` and verify the first data row starts with a 2-letter state code, not a row number. | Data rows begin with state abbreviations (e.g., "AK", "AL"). No R row-number column. |
| 4.2 | Open `output/dmv_retention_by_institution.csv` and verify the first data row starts with a numeric unitid. | Data rows begin with a 6-digit IPEDS unitid, not a sequential row number. |
| 4.3 | In console output, confirm the formatted summary contains all four sections: (1) "DMV GRADUATE RETENTION" header, (2) "Combined DMV retention rate", (3) "Combined DMV rate by institution type", (4) "In-state retention by state". | All four sections appear with formatted output including equals-sign and dash separators. |
| 4.4 | Delete the `output/` directory (`rm -rf output`), then run `Rscript dmv_retention.R 2>&1`. Check that `output/` is recreated with both CSV files. Restore `.gitkeep` afterward (`touch output/.gitkeep`). | The `output/` directory is automatically created. Both `state_retention.csv` and `dmv_retention_by_institution.csv` are written successfully. Console shows "Created output/ directory." |

## End-to-End: Full Pipeline Validation

**Purpose:** Verify that a single execution of the script with real data produces all expected outputs, from data loading through final summary, with no errors or unexpected warnings.

**Steps:**

1. Ensure CONFIG paths in `dmv_retention.R` (lines 8-10) point to real ICPSR `.dta` files.
2. Delete `output/` directory: `rm -rf dmv-retention/output`
3. Run: `cd dmv-retention && Rscript dmv_retention.R 2>&1 | tee /tmp/dmv_full_output.txt; echo "Exit: $?"`
4. Verify exit code is 0.
5. Verify `output/state_retention.csv` exists with 51+ unique states and 3 institution types.
6. Verify `output/dmv_retention_by_institution.csv` exists with DC/MD/VA institutions.
7. In `/tmp/dmv_full_output.txt`, verify: (a) data loading messages, (b) computation messages, (c) DMV overall rate, (d) formatted summary table, (e) "Script complete" at the end.
8. Confirm no R error messages (lines starting with "Error in" or "Error:") in the output.
9. Restore `.gitkeep`: `touch dmv-retention/output/.gitkeep`

## Human Verification Required

### AC1.1 — State rates match published paper within ±2pp for ≥80% of spot-checks

**Why manual:** Reference values must be read by a human from Appendix Figure A4 of Conzelmann et al. (2023), which is a published figure in a journal paper, not machine-readable data.

**Steps:**

1. Run `Rscript dmv_retention.R 2>&1` with real ICPSR data.
2. Observe the "VALIDATION SKIPPED" warning (expected because `PUBLISHED_RETENTION` has NA placeholders).
3. Open the paper at https://doi.org/10.1002/pam.22524 and navigate to Appendix Figure A4.
4. Read at least 10 state × inst_type retention rates from the figure (e.g., CA 4yr_public, TX 4yr_public, NY 4yr_public, FL 4yr_public, IL 4yr_public, MA 4yr_private_nonprofit, NY 4yr_private_nonprofit, PA 4yr_private_nonprofit, CA 2yr, TX 2yr).
5. Enter these values as decimals (e.g., 0.72 for 72%) into the `PUBLISHED_RETENTION` data frame in `dmv_retention.R` lines 281-290, replacing the `NA_real_` placeholders.
6. Re-run the script.
7. Confirm the validation table prints with columns `state`, `inst_type`, `reference`, `computed`, `diff_pp`, `pass`.
8. Confirm the summary line reads "Result: X/Y checks pass (NN%)" where NN >= 80.
9. Confirm "VALIDATION PASSED" appears.

### AC2.4 — Multi-state metro geographies correctly counted as DMV-retained

**Why manual:** Verifying that a LinkedIn geography spanning multiple DMV states (e.g., "Greater Washington DC Area") is correctly resolved requires tracing the crosswalk semantics for a known geography.

**Steps:**

1. Run `Rscript dmv_retention.R 2>&1` with real ICPSR data.
2. Open `output/dmv_retention_by_institution.csv`.
3. Find George Washington University (or another institution known to be in the DC metro area that spans DC, MD, VA).
4. Note its `dmv_retention_rate` and `n_alumni_in_dmv`.
5. In the code (`dmv_retention.R` line 365), confirm the logic is `is_dmv = !is.na(li_state) & li_state %in% DMV_STATES`.
6. To verify this works for a multi-state metro: add a diagnostic print after line 365 such as `print(inst_geo_dmv %>% filter(inst_name == "George Washington University") %>% select(unitid, inst_name, li_state, is_dmv, n_alumni))`.
7. Confirm that alumni in LinkedIn geographies mapping to any of DC, MD, or VA all have `is_dmv = TRUE`, not just alumni in the institution's home state.
8. Remove the diagnostic print after verification.

## Traceability

| Acceptance Criterion | Automated Test | Manual Step |
|----------------------|----------------|-------------|
| dmv-retention.AC1.1 | N/A (human-verification) | Human Verification: AC1.1 above |
| dmv-retention.AC1.2 | `tests/data-dependent-tests.sh` (lines 138-156) | Phase 2, Step 2.2 |
| dmv-retention.AC1.3 | `tests/data-dependent-tests.sh` (lines 158-177) | Phase 2, Step 2.1 |
| dmv-retention.AC1.4 | `tests/ac1-4-home-state-geo-warning.R` | Phase 2, Step 2.4 |
| dmv-retention.AC1.5 | `tests/ac1-5-missing-data-file.sh` | Phase 1, Step 1.3 |
| dmv-retention.AC2.1 | `tests/data-dependent-tests.sh` (lines 179-184) | Phase 3, Step 3.1 |
| dmv-retention.AC2.2 | `tests/data-dependent-tests.sh` (lines 186-197) | Phase 3, Step 3.2 |
| dmv-retention.AC2.3 | `tests/data-dependent-tests.sh` (lines 199-225) | Phase 3, Steps 3.3-3.5 |
| dmv-retention.AC2.4 | N/A (human-verification) | Human Verification: AC2.4 above |
| dmv-retention.AC2.5 | `tests/ac2-5-missing-dmv-state-warning.R` | N/A (fully automated) |
| dmv-retention.AC3.1 | `tests/data-dependent-tests.sh` (lines 227-233) | Phase 4, Step 4.1 |
| dmv-retention.AC3.2 | `tests/data-dependent-tests.sh` (lines 235-241) | Phase 4, Step 4.2 |
| dmv-retention.AC3.3 | `tests/data-dependent-tests.sh` (lines 243-291) | Phase 4, Step 4.3 |
| dmv-retention.AC3.4 | `tests/ac3-4-output-dir-creation.sh` | Phase 4, Step 4.4 |
