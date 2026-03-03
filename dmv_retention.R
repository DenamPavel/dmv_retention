# =============================================================================
# SECTION 1: CONFIG
# Edit paths below before running. All other constants are set correctly for
# the Conzelmann et al. (2023) replication.
# =============================================================================

# Paths to locally downloaded ICPSR .dta files.
# Download from: https://www.icpsr.umich.edu/web/ICPSR/studies/38762
ICPSR_INST_GEO_PATH  <- "data/REPLACE_WITH_INST_GEO_FILENAME.dta"
ICPSR_CROSSWALK_PATH <- "data/REPLACE_WITH_CROSSWALK_FILENAME.dta"
ICPSR_INST_META_PATH <- "data/REPLACE_WITH_INST_META_FILENAME.dta"

# States that form the combined DMV region.
DMV_STATES <- c("DC", "MD", "VA")

# Validation tolerance for spot-check against paper's Appendix Figure A4
# (in percentage points — e.g., 2 means ±2pp tolerance).
VALIDATION_TOLERANCE_PP <- 2

# Minimum pass rate for the spot-check (0–1). Script warns if below this.
VALIDATION_MIN_PASS_RATE <- 0.80

# =============================================================================
# SECTION 2: LIBRARIES
# =============================================================================

library(haven)   # read_dta(): read Stata .dta files
library(dplyr)   # data manipulation

# =============================================================================
# SECTION 3: HELPERS
# =============================================================================

# Write a data frame to CSV without R's default row-number column.
# na = "" converts both NA and NaN values to empty strings in the output file.
# NaN arises from 0/0 division (e.g., retention_rate for a state with zero alumni)
# and will appear as an empty cell in the CSV, not "NaN".
noRowNamesCSV <- function(x, file) {
  write.csv(x, file, row.names = FALSE, na = "")
}

# Validate computed state retention rates against published paper values.
# Returns a data frame with one row per spot-check entry showing pass/fail.
# Arguments:
#   computed  — data frame with columns: state, inst_type, retention_rate
#   published — data frame with columns: state, inst_type, published_rate
#   tolerance — maximum allowed absolute difference (in rate units, e.g., 0.02 = 2pp)
validate_state_retention <- function(computed, published, tolerance) {
  # Placeholder — implemented in Phase 3
  stop("validate_state_retention() not yet implemented")
}

# =============================================================================
# SECTION 4: DATA LOADING & VALIDATION
# =============================================================================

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

# =============================================================================
# SECTION 5: STATE RETENTION COMPUTATION
# =============================================================================

# Implemented in Phase 3

# =============================================================================
# SECTION 6: DMV COMBINED METRIC
# =============================================================================

# Implemented in Phase 4

# =============================================================================
# SECTION 7: OUTPUT
# =============================================================================

# Implemented in Phase 5
