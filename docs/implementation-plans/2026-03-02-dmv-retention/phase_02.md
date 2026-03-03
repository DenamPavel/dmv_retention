# DMV Graduate Retention Implementation Plan

**Goal:** Implement Section 4 (DATA LOADING & VALIDATION) — load all three ICPSR data files,
validate structure, and fail with informative errors if files are missing or malformed.

**Architecture:** File-existence check → haven::read_dta() load → column validation → row-count
check → diagnostic print. All validation uses stop() with descriptive messages. No DB
connections.

**Tech Stack:** R 4.5.1, haven::read_dta(), dplyr

**Scope:** 5 phases from original design (phases 1–5)

**Codebase verified:** 2026-03-02

---

## Acceptance Criteria Coverage

### dmv-retention.AC1: State-level retention rates replicate the paper

- **dmv-retention.AC1.5 Failure:** Script stops with an informative error message if any
  required ICPSR data file is not found at the configured path

---

## Implementation Notes

**Column name uncertainty:** The exact variable names in the ICPSR `.dta` files are not
publicly documented. The design spec names them `unitid`, `li_geo_id`, and `n_alumni` — these
are the expected names. When you first run the script with real data, print `colnames()` of each
loaded data frame and update the `EXPECTED_COLS_*` constants if they differ. The validation code
intentionally prints all actual columns in the error message to help you identify the correct
names.

**Labelled vectors:** `haven::read_dta()` returns Stata value-labelled columns as `labelled`
class vectors, not R factors. Institution type in `inst_meta` is likely a labelled numeric
column. Phase 3 will handle the conversion to character strings ("4yr_public", etc.) — Phase 2
only validates that the column exists.

---

<!-- START_TASK_0 -->
### Task 0: Identify actual ICPSR data filenames (prerequisite)

**Verifies:** (prerequisite — enables AC1.5 verification with real file paths)

**Files:** None — this task updates CONFIG constants only

**Step 1: Download and extract the ICPSR dataset**

Go to the ICPSR download page for the "Grads on the Go" study:
https://www.icpsr.umich.edu/web/ICPSR/studies/38762

Log in (free account) and download the Stata format. Extract the archive to `data/`.

**Step 2: List the `.dta` files in the extracted archive**

```bash
ls data/*.dta
```

You will see three `.dta` files. Based on the study structure, they are typically named
something like:
- `ICPSR_38762-0001.dta` — institution × LinkedIn geography file (inst_geo)
- `ICPSR_38762-0002.dta` — crosswalk file
- `ICPSR_38762-0003.dta` — institution metadata file (inst_meta)

The exact names depend on the archive version. Note them for the next step.

**Step 3: Update CONFIG paths in `dmv_retention.R`**

Open `dmv_retention.R` and replace the three placeholder paths in SECTION 1 (CONFIG):

```r
# Before (placeholders):
ICPSR_INST_GEO_PATH  <- "data/REPLACE_WITH_INST_GEO_FILENAME.dta"
ICPSR_CROSSWALK_PATH <- "data/REPLACE_WITH_CROSSWALK_FILENAME.dta"
ICPSR_INST_META_PATH <- "data/REPLACE_WITH_INST_META_FILENAME.dta"

# After (your actual filenames):
ICPSR_INST_GEO_PATH  <- "data/ICPSR_38762-0001.dta"   # institution × geography
ICPSR_CROSSWALK_PATH <- "data/ICPSR_38762-0002.dta"   # crosswalk
ICPSR_INST_META_PATH <- "data/ICPSR_38762-0003.dta"   # institution metadata
```

**This task is complete when:** All three `.dta` files exist in `data/` and their paths are
set correctly in the CONFIG section. Do not proceed to Task 1 until this is done.
<!-- END_TASK_0 -->

<!-- START_TASK_1 -->
### Task 1: Implement Section 4 — DATA LOADING & VALIDATION

**Verifies:** dmv-retention.AC1.5

**Files:**
- Modify: `dmv_retention.R` — replace the `# Implemented in Phase 2` comment in SECTION 4
  with the data loading and validation code below

**Step 1: Replace the SECTION 4 placeholder**

Open `dmv_retention.R`. Find this block (it's near the bottom of the current file):

```r
# =============================================================================
# SECTION 4: DATA LOADING & VALIDATION
# =============================================================================

# Implemented in Phase 2
```

Replace the `# Implemented in Phase 2` comment with:

```r
# Expected column names. Update these if the actual ICPSR file uses different names.
# Run the script once with real data and check the error message for actual column names.
EXPECTED_COLS_INST_GEO  <- c("unitid", "li_geo_id", "n_alumni")
EXPECTED_COLS_CROSSWALK <- c("li_geo_id", "cbsa_code", "state")
EXPECTED_COLS_INST_META <- c("unitid", "inst_name", "state", "inst_type")

# Helper: check that a file exists; stop with an informative error if not.
check_file_exists <- function(path, label) {
  if (!file.exists(path)) {
    stop(
      label, " file not found at: ", path, "\n",
      "Set the correct path in the CONFIG section at the top of this script.\n",
      "Download the ICPSR data from https://www.icpsr.umich.edu/ and see README.md."
    )
  }
}

# Helper: check that required columns are present in a data frame.
# Prints all actual columns in the error message so you can identify the correct names.
check_cols_present <- function(df, expected_cols, label) {
  missing <- setdiff(expected_cols, colnames(df))
  if (length(missing) > 0) {
    stop(
      label, " is missing expected columns: ", paste(missing, collapse = ", "), "\n",
      "Actual columns in file: ", paste(colnames(df), collapse = ", "), "\n",
      "Update the EXPECTED_COLS_", toupper(gsub(" ", "_", label)),
      " constant in SECTION 4 to match the actual column names."
    )
  }
}

message("--- Loading ICPSR data files ---")

# Load inst_geo: one row per institution × LinkedIn geography pair
check_file_exists(ICPSR_INST_GEO_PATH, "inst_geo")
inst_geo <- haven::read_dta(ICPSR_INST_GEO_PATH)
check_cols_present(inst_geo, EXPECTED_COLS_INST_GEO, "inst_geo")
message("inst_geo loaded: ", nrow(inst_geo), " rows, ", ncol(inst_geo), " columns")
message("  Columns: ", paste(colnames(inst_geo), collapse = ", "))

# Load crosswalk: LinkedIn geography → CBSA → state
check_file_exists(ICPSR_CROSSWALK_PATH, "crosswalk")
crosswalk <- haven::read_dta(ICPSR_CROSSWALK_PATH)
check_cols_present(crosswalk, EXPECTED_COLS_CROSSWALK, "crosswalk")
message("crosswalk loaded: ", nrow(crosswalk), " rows, ", ncol(crosswalk), " columns")
message("  Columns: ", paste(colnames(crosswalk), collapse = ", "))

# Load inst_meta: institution metadata (unitid, name, state, type)
check_file_exists(ICPSR_INST_META_PATH, "inst_meta")
inst_meta <- haven::read_dta(ICPSR_INST_META_PATH)
check_cols_present(inst_meta, EXPECTED_COLS_INST_META, "inst_meta")
message("inst_meta loaded: ", nrow(inst_meta), " rows, ", ncol(inst_meta), " columns")
message("  Columns: ", paste(colnames(inst_meta), collapse = ", "))

# Plausibility checks: warn if row counts are far outside expected ranges
# inst_geo: ~2,600 institutions × up to 15 geos → expect 10,000–50,000 rows
if (nrow(inst_geo) < 10000 || nrow(inst_geo) > 50000) {
  warning("inst_geo row count (", nrow(inst_geo), ") is outside expected range 10,000–50,000.")
}
# crosswalk: ~278 LinkedIn geographies → expect 200–500 rows
if (nrow(crosswalk) < 200 || nrow(crosswalk) > 500) {
  warning("crosswalk row count (", nrow(crosswalk), ") is outside expected range 200–500.")
}
# inst_meta: ~2,600 institutions → expect 1,000–5,000 rows
if (nrow(inst_meta) < 1000 || nrow(inst_meta) > 5000) {
  warning("inst_meta row count (", nrow(inst_meta), ") is outside expected range 1,000–5,000.")
}

message("--- Data loading complete ---")
```

**Step 2: Verify the script still parses**

```bash
Rscript -e 'parse(file="dmv_retention.R")'
```

Expected: No output (clean exit).

**Step 3: Verify AC1.5 — script stops with informative error on missing file**

The CONFIG section currently has placeholder paths (`"data/REPLACE_WITH_INST_GEO_FILENAME.dta"`),
so running the script will trigger the file-not-found error. Run:

```bash
Rscript dmv_retention.R 2>&1 | head -10
```

Expected output (exact wording may vary, but must include path and instructions):
```
--- Loading ICPSR data files ---
Error in check_file_exists(ICPSR_INST_GEO_PATH, "inst_geo") :
  inst_geo file not found at: data/REPLACE_WITH_INST_GEO_FILENAME.dta
  Set the correct path in the CONFIG section at the top of this script.
  Download the ICPSR data from https://www.icpsr.umich.edu/ and see README.md.
```

The error must include: (1) which file was not found, (2) the configured path, and (3) where to
find the data. If the output does not contain the path and instructions, debug the
`check_file_exists()` function.

**Step 4: Commit**

```bash
git add dmv_retention.R
git commit -m "feat: implement data loading and validation (Section 4)"
```
<!-- END_TASK_1 -->
