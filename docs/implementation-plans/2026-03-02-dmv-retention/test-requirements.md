# Test Requirements

## Overview

This project is a single R analysis script (`dmv_retention.R`) with no test framework. There are no unit test harnesses (no testthat, no shiny tests). Verification falls into two categories:

1. **Automated-script:** Run the R script (or isolated R expressions) with controlled inputs and inspect console output, exit codes, or output CSV files for expected patterns and values. These can be executed from the command line via `Rscript` and checked with standard shell tools (`grep`, `diff`, `wc`, `head`).

2. **Human-verification:** Criteria that require reading a published academic paper, visually comparing figures, or exercising judgment about whether computed values are "close enough" to a reference that is not machine-readable.

Phase 1 (Project Setup) has no acceptance criteria and is excluded from this document.

---

## AC Coverage

### dmv-retention.AC1: State-level retention rates replicate the paper

#### dmv-retention.AC1.1
- **Type:** human-verification
- **How to verify:**
  1. Run the full script: `Rscript dmv_retention.R 2>&1`
  2. Locate the "Validation spot-check vs. Appendix Figure A4" section in the console output
  3. Confirm that the `PUBLISHED_RETENTION` data frame has been populated with real values (output must NOT contain "VALIDATION SKIPPED")
  4. Open Conzelmann et al. (2023) Appendix Figure A4 (DOI: 10.1002/pam.22524)
  5. Compare the computed rates printed in the validation table against the figure for the spot-check states
  6. Confirm that at least 80% of the spot-check entries show `pass = TRUE` (within +/-2 percentage points)
- **Expected output:** Console prints a validation table with columns `state`, `inst_type`, `reference`, `computed`, `diff_pp`, `pass`. The summary line reads "Result: X/Y checks pass (NN%)" where NN >= 80. The message "VALIDATION PASSED" appears.
- **Justification:** The reference values come from a published academic paper's appendix figure (Appendix Figure A4). These values must be read by a human from the paper and entered into the `PUBLISHED_RETENTION` data frame. The figure is not machine-readable, and the comparison requires judgment about whether the methodology is confirmed correct.

#### dmv-retention.AC1.2
- **Type:** automated-script
- **How to verify:**
  1. Run the full script with real ICPSR data: `Rscript dmv_retention.R`
  2. Inspect the output CSV: `head -1 output/state_retention.csv` to confirm columns exist
  3. Check that all three institution types appear: `cut -d',' -f2 output/state_retention.csv | sort -u`
  4. Verify the three expected values are present: `4yr_public`, `4yr_private_nonprofit`, `2yr`
- **Expected output:** The `inst_type` column in `output/state_retention.csv` contains exactly three distinct values: `2yr`, `4yr_private_nonprofit`, `4yr_public`. Each state has up to three rows (one per institution type).

#### dmv-retention.AC1.3
- **Type:** automated-script
- **How to verify:**
  1. Run the full script with real ICPSR data: `Rscript dmv_retention.R`
  2. Extract unique states from the output: `cut -d',' -f1 output/state_retention.csv | sort -u | tail -n +2`
  3. Count the unique states: should be 51 (50 states + DC)
  4. Check that the console output does NOT contain errors about missing states (notes about specific inst_types having no institutions in certain states are acceptable)
- **Expected output:** `output/state_retention.csv` contains rows for all 50 states + DC. The unique state count from column 1 is 51. States with few institutions may show high or low retention rates but are still present.

#### dmv-retention.AC1.4
- **Type:** automated-script
- **How to verify:**
  1. Run the full script with real ICPSR data, capturing stderr: `Rscript dmv_retention.R 2>&1 | grep -i "home-state geography"`
  2. Confirm the warning is present and lists institution names and states
  3. To verify these institutions are excluded from the numerator (not counted as zero), cross-check: for any institution named in the warning, look up its row in `output/state_retention.csv` — its state's `n_alumni_in_state` should not include that institution's alumni
- **Expected output:** Console output contains a warning matching the pattern: `N institution(s) have no home-state geography in their top-15 LinkedIn geos and are excluded from the retention numerator:` followed by institution names and states. If no institutions in the real data have this condition, the warning will not appear (which is also acceptable — the code path exists and would fire if the condition were met).

#### dmv-retention.AC1.5
- **Type:** automated-script
- **How to verify:**
  1. Temporarily set an invalid file path in the CONFIG section (e.g., `ICPSR_INST_GEO_PATH <- "data/NONEXISTENT_FILE.dta"`)
  2. Run: `Rscript dmv_retention.R 2>&1`
  3. Check that the script exits with a non-zero exit code: `echo $?` should print a non-zero value
  4. Check that the error message contains the file path and instructions: `Rscript dmv_retention.R 2>&1 | grep -c "file not found at"` should return 1
  5. Restore the original CONFIG path after testing
- **Expected output:** The script stops with an error message containing: (1) the label of the missing file (e.g., "inst_geo"), (2) the configured path, (3) instructions to download from ICPSR. Exit code is non-zero.

---

### dmv-retention.AC2: Combined DMV retention rate is computed correctly

#### dmv-retention.AC2.1
- **Type:** automated-script
- **How to verify:**
  1. Run the full script: `Rscript dmv_retention.R 2>&1`
  2. Check console output for the combined DMV rate: `Rscript dmv_retention.R 2>&1 | grep "DMV overall retention rate"`
  3. Verify the line contains a percentage, an institution count, and a total alumni count
  4. Confirm the rate is a plausible value (between 0% and 100%)
- **Expected output:** Console output contains a line matching: `DMV overall retention rate: XX.X%  (N institutions, N total alumni)` where XX.X is between 0.0 and 100.0.

#### dmv-retention.AC2.2
- **Type:** automated-script
- **How to verify:**
  1. Run the full script: `Rscript dmv_retention.R 2>&1`
  2. Check the summary table in console output for the "Combined DMV rate by institution type" section
  3. Verify all three institution types appear: `Rscript dmv_retention.R 2>&1 | grep -E "(4yr_public|4yr_private_nonprofit|2yr)" | grep -c "%"` should return at least 3
- **Expected output:** The console summary table section "Combined DMV rate by institution type" lists three rows: `4yr_public`, `4yr_private_nonprofit`, and `2yr`, each with a percentage and institution count.

#### dmv-retention.AC2.3
- **Type:** automated-script
- **How to verify:**
  1. Run the full script: `Rscript dmv_retention.R`
  2. Verify the institution-level CSV exists and has content: `wc -l output/dmv_retention_by_institution.csv` should return more than 1 (header + data rows)
  3. Verify it contains institutions from DC, MD, and VA: `cut -d',' -f3 output/dmv_retention_by_institution.csv | sort -u | tail -n +2`
  4. Verify each row has a `dmv_retention_rate` value: `cut -d',' -f5 output/dmv_retention_by_institution.csv | tail -n +2 | head -5`
- **Expected output:** `output/dmv_retention_by_institution.csv` contains one row per DC/MD/VA institution. The `state` column contains only DC, MD, and/or VA. Each row has a numeric `dmv_retention_rate` between 0 and 1.

#### dmv-retention.AC2.4
- **Type:** human-verification
- **How to verify:**
  1. Run the full script: `Rscript dmv_retention.R`
  2. Identify the "Greater Washington DC Area" (or similar multi-state metro) LinkedIn geography in the crosswalk data
  3. Verify in the code that the `is_dmv` flag is set via `li_state %in% DMV_STATES` — meaning any geography whose crosswalk state is DC, MD, or VA is counted as DMV-retained
  4. Check a specific institution known to be in the DC metro area (e.g., George Washington University) and confirm its `dmv_retention_rate` in `output/dmv_retention_by_institution.csv` reflects alumni in all three DMV states, not just the institution's home state
  5. Optionally, inspect the intermediate `inst_geo_dmv` data frame by adding a diagnostic print to the script
- **Justification:** Verifying that a multi-state metro geography is correctly counted as DMV-retained requires understanding the crosswalk mapping and the semantics of the `is_dmv` flag. The code logic (`li_state %in% DMV_STATES`) handles this correctly by design, but confirming it requires a human to trace through the data for a specific known multi-state geography. There is no automated way to know which LinkedIn geographies span multiple states without reference to the crosswalk semantics.

#### dmv-retention.AC2.5
- **Type:** automated-script
- **How to verify:**
  1. To test this edge case, temporarily modify the CONFIG to exclude one DMV state. For example, add a filter after data loading: `inst_meta <- inst_meta %>% dplyr::filter(state != "DC")`
  2. Run: `Rscript dmv_retention.R 2>&1 | grep -i "No institutions from"`
  3. Confirm the warning message appears and names the missing state (e.g., "No institutions from DC found in the data")
  4. Restore the original script after testing
  5. Alternatively, with unmodified real data: `Rscript dmv_retention.R 2>&1 | grep -i "No institutions from"` — if all three DMV states have institutions (expected), no warning appears, which is correct behavior
- **Expected output:** When a DMV state has no institutions, the console prints: `No institutions from [STATE] found in the data.` followed by diagnostic guidance. With real data where all three states are present, no warning is produced (correct behavior).

---

### dmv-retention.AC3: Clean R output

#### dmv-retention.AC3.1
- **Type:** automated-script
- **How to verify:**
  1. Run the full script: `Rscript dmv_retention.R`
  2. Verify the file exists: `test -f output/state_retention.csv && echo "EXISTS" || echo "MISSING"`
  3. Verify the header row matches the exact column contract: `head -1 output/state_retention.csv`
  4. Expected header: `state,inst_type,n_institutions,retention_rate,n_alumni_total,n_alumni_in_state`
  5. Verify no row-number column: the first field of data rows should be a 2-letter state code, not a number
- **Expected output:** `output/state_retention.csv` exists. The header row is exactly `state,inst_type,n_institutions,retention_rate,n_alumni_total,n_alumni_in_state`. Data rows begin with a state abbreviation (not a row number). File has more than 1 row.

#### dmv-retention.AC3.2
- **Type:** automated-script
- **How to verify:**
  1. Run the full script: `Rscript dmv_retention.R`
  2. Verify the file exists: `test -f output/dmv_retention_by_institution.csv && echo "EXISTS" || echo "MISSING"`
  3. Verify the header row matches the exact column contract: `head -1 output/dmv_retention_by_institution.csv`
  4. Expected header: `unitid,inst_name,state,inst_type,dmv_retention_rate,n_alumni_total,n_alumni_in_dmv`
  5. Verify no row-number column: the first field of data rows should be a numeric unitid, not a sequential row number
- **Expected output:** `output/dmv_retention_by_institution.csv` exists. The header row is exactly `unitid,inst_name,state,inst_type,dmv_retention_rate,n_alumni_total,n_alumni_in_dmv`. Data rows begin with an institution's IPEDS unitid. File has more than 1 row.

#### dmv-retention.AC3.3
- **Type:** automated-script
- **How to verify:**
  1. Run the full script, capturing stdout: `Rscript dmv_retention.R 2>&1`
  2. Check for the summary header: `Rscript dmv_retention.R 2>&1 | grep -c "DMV GRADUATE RETENTION"`
  3. Check for the combined DMV rate: `Rscript dmv_retention.R 2>&1 | grep -c "Combined DMV retention rate"`
  4. Check for institution type breakdown: `Rscript dmv_retention.R 2>&1 | grep -c "Combined DMV rate by institution type"`
  5. Check for individual state comparison: `Rscript dmv_retention.R 2>&1 | grep -c "In-state retention by state"`
  6. All four grep counts should return 1
- **Expected output:** Console output contains a formatted summary table with: (1) a header line "DMV GRADUATE RETENTION -- SUMMARY", (2) the combined DMV rate with institution count, (3) a "Combined DMV rate by institution type" section with three institution types, (4) an "In-state retention by state" section showing DC, MD, and VA rates for comparison.

#### dmv-retention.AC3.4
- **Type:** automated-script
- **How to verify:**
  1. Remove the output directory: `rm -rf output`
  2. Verify it is gone: `test -d output && echo "EXISTS" || echo "GONE"` -- should print "GONE"
  3. Run the dir.create() logic in isolation: `Rscript -e 'if (!dir.exists("output")) { dir.create("output", recursive = TRUE, showWarnings = FALSE); message("Created output/ directory.") }; stopifnot(dir.exists("output")); message("AC3.4 PASS")'`
  4. Verify the directory now exists: `test -d output && echo "EXISTS" || echo "MISSING"` -- should print "EXISTS"
  5. Restore the `.gitkeep` file: `touch output/.gitkeep`
- **Expected output:** After deleting `output/` and running the dir.create() code, the directory is recreated. The R expression prints "Created output/ directory." followed by "AC3.4 PASS". The script does not fail due to a missing output directory.

---

## Summary Table

| AC ID | AC Name | Type | Verification Method |
|-------|---------|------|---------------------|
| dmv-retention.AC1.1 | State rates match paper within +/-2pp for >=80% of spot-check | human-verification | Run script, read Appendix Figure A4, compare validation table output |
| dmv-retention.AC1.2 | Rates computed by institution type | automated-script | Check `inst_type` column in `output/state_retention.csv` for three distinct values |
| dmv-retention.AC1.3 | All 50 states + DC appear in output | automated-script | Count unique states in `output/state_retention.csv`; expect 51 |
| dmv-retention.AC1.4 | Missing home-state geos excluded and warned | automated-script | Grep console output for "home-state geography" warning |
| dmv-retention.AC1.5 | Informative error on missing data file | automated-script | Run with invalid path; check non-zero exit and error message content |
| dmv-retention.AC2.1 | Combined DMV retention rate produced | automated-script | Grep console for "DMV overall retention rate" with percentage |
| dmv-retention.AC2.2 | DMV rate by institution type | automated-script | Grep console summary for all three institution types with percentages |
| dmv-retention.AC2.3 | Institution-level DMV breakdown | automated-script | Verify `output/dmv_retention_by_institution.csv` exists with DC/MD/VA rows |
| dmv-retention.AC2.4 | Multi-state metro geos counted as DMV | human-verification | Trace crosswalk mapping for a known multi-state geography; inspect institution results |
| dmv-retention.AC2.5 | Warning if DMV state has no institutions | automated-script | Temporarily filter out a DMV state; grep for "No institutions from" warning |
| dmv-retention.AC3.1 | state_retention.csv with correct columns | automated-script | Check file exists; verify header matches exact column contract |
| dmv-retention.AC3.2 | dmv_retention_by_institution.csv with correct columns | automated-script | Check file exists; verify header matches exact column contract |
| dmv-retention.AC3.3 | Summary table printed to console | automated-script | Grep console output for summary header, combined rate, type breakdown, state comparison |
| dmv-retention.AC3.4 | output/ directory auto-created | automated-script | Delete output/, run dir.create() logic, verify directory exists |
