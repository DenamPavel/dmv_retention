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
  result <- dplyr::left_join(published, computed, by = c("state", "inst_type")) %>%
    dplyr::mutate(
      diff      = abs(retention_rate - published_rate),
      pass      = !is.na(diff) & diff <= tolerance,
      computed  = round(retention_rate * 100, 1),
      reference = round(published_rate * 100, 1),
      diff_pp   = round(diff * 100, 1)
    ) %>%
    dplyr::select(state, inst_type, reference, computed, diff_pp, pass)
  result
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

message("--- Computing state retention rates ---")

# Step 1: Normalize institution type to character strings.
# haven::read_dta() returns Stata labelled vectors; as_factor() converts them to R factors.
# Inspect the actual factor levels to verify they match the target strings below.
inst_meta_clean <- inst_meta %>%
  haven::as_factor() %>%
  mutate(
    inst_type = as.character(inst_type),
    # Recode Stata labels to the canonical strings used throughout this script.
    # If the actual labels differ from these left-hand values, update them here.
    inst_type = dplyr::recode(
      inst_type,
      "4-year public"              = "4yr_public",
      "4-year private non-profit"  = "4yr_private_nonprofit",
      "2-year"                     = "2yr",
      # Add more mappings here if your data uses different label text.
      # Run: unique(inst_meta_clean$inst_type) after loading to see all values.
      .default = inst_type   # keep any unrecognised values as-is (will surface in output)
    )
  )

# Verify all three expected institution types are present.
actual_types <- sort(unique(inst_meta_clean$inst_type))
expected_types <- sort(c("4yr_public", "4yr_private_nonprofit", "2yr"))
if (!all(expected_types %in% actual_types)) {
  warning(
    "Not all expected institution types found after recode.\n",
    "Expected: ", paste(expected_types, collapse = ", "), "\n",
    "Actual:   ", paste(actual_types,   collapse = ", "), "\n",
    "Update the recode() call in SECTION 5 to match the actual Stata labels."
  )
}

# Step 2: Join inst_geo with inst_meta to get each institution's home state and type.
# Left join so all inst_geo rows are kept even if inst_meta is missing for a unitid.
inst_geo_meta <- inst_geo %>%
  dplyr::left_join(
    inst_meta_clean %>% dplyr::select(unitid, inst_name, inst_state = state, inst_type),
    by = "unitid"
  )

# Step 3: Join crosswalk to get the state each LinkedIn geography represents.
# crosswalk$state is the state the li_geo_id maps to ("li_state").
inst_geo_full <- inst_geo_meta %>%
  dplyr::left_join(
    crosswalk %>% dplyr::select(li_geo_id, li_state = state),
    by = "li_geo_id"
  )

# Step 4: Identify and warn about institutions whose home state is absent from top-15 geos.
# These institutions will have zero rows where li_state == inst_state.
# They are excluded from the retention numerator but still contribute to the denominator.
inst_missing_home_geo <- inst_geo_full %>%
  dplyr::filter(!is.na(inst_state)) %>%
  dplyr::group_by(unitid, inst_name, inst_state) %>%
  dplyr::summarise(
    home_state_present = any(li_state == inst_state, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  dplyr::filter(!home_state_present)

if (nrow(inst_missing_home_geo) > 0) {
  warning(
    nrow(inst_missing_home_geo), " institution(s) have no home-state geography in their ",
    "top-15 LinkedIn geos and are excluded from the retention numerator:\n",
    paste0(
      "  ", inst_missing_home_geo$inst_name, " (", inst_missing_home_geo$inst_state, ")",
      collapse = "\n"
    )
  )
}

# Step 5: Compute institution-level retention numerators and denominators.
inst_retention <- inst_geo_full %>%
  dplyr::filter(!is.na(inst_state), !is.na(inst_type)) %>%
  dplyr::group_by(unitid, inst_name, inst_state, inst_type) %>%
  dplyr::summarise(
    n_alumni_total    = sum(n_alumni, na.rm = TRUE),
    n_alumni_in_state = sum(n_alumni[li_state == inst_state], na.rm = TRUE),
    .groups = "drop"
  )

# Step 6: Aggregate to state × institution-type level.
state_retention <- inst_retention %>%
  dplyr::group_by(state = inst_state, inst_type) %>%
  dplyr::summarise(
    n_institutions    = dplyr::n(),
    n_alumni_total    = sum(n_alumni_total),
    n_alumni_in_state = sum(n_alumni_in_state),
    retention_rate    = n_alumni_in_state / n_alumni_total,
    .groups = "drop"
  )

# Verify all 51 state/DC entries appear for each institution type (AC1.3).
expected_states <- c(
  "AL","AK","AZ","AR","CA","CO","CT","DE","DC","FL","GA","HI","ID","IL","IN",
  "IA","KS","KY","LA","ME","MD","MA","MI","MN","MS","MO","MT","NE","NV","NH",
  "NJ","NM","NY","NC","ND","OH","OK","OR","PA","RI","SC","SD","TN","TX","UT",
  "VT","VA","WA","WV","WI","WY"
)
for (itype in c("4yr_public", "4yr_private_nonprofit", "2yr")) {
  present <- state_retention %>%
    dplyr::filter(inst_type == itype) %>%
    dplyr::pull(state)
  missing_states <- setdiff(expected_states, present)
  if (length(missing_states) > 0) {
    message(
      "Note: ", itype, " has no institutions in: ",
      paste(missing_states, collapse = ", ")
    )
  }
}

message("State retention computed for ", nrow(state_retention), " state × inst_type rows.")

# ---------------------------------------------------------------------------
# Validation: spot-check against Conzelmann et al. (2023) Appendix Figure A4
# ---------------------------------------------------------------------------
# IMPORTANT: Replace the values below with the actual published values from
# Appendix Figure A4 of the paper. Values are in-state retention rates (0–1).
# Read at least 10 state × inst_type pairs spanning low/mid/high retention.
# The paper: https://doi.org/10.1002/pam.22524
#
# Format: state (2-letter), inst_type ("4yr_public" / "4yr_private_nonprofit" / "2yr"),
#         published_rate (decimal 0–1, e.g., 0.72 for 72%)

PUBLISHED_RETENTION <- data.frame(
  state = c(
    "CA", "TX", "NY", "FL", "IL",
    "MA", "NY", "PA",
    "CA", "TX"
  ),
  inst_type = c(
    "4yr_public", "4yr_public", "4yr_public", "4yr_public", "4yr_public",
    "4yr_private_nonprofit", "4yr_private_nonprofit", "4yr_private_nonprofit",
    "2yr", "2yr"
  ),
  # ---- REPLACE THESE NA VALUES WITH ACTUAL FIGURE A4 VALUES ----
  # Values are in-state retention rates (0–1), e.g., 0.72 for 72%.
  # Read them from Appendix Figure A4 of the paper:
  # https://doi.org/10.1002/pam.22524
  published_rate = c(
    NA_real_,  # CA 4yr_public
    NA_real_,  # TX 4yr_public
    NA_real_,  # NY 4yr_public
    NA_real_,  # FL 4yr_public
    NA_real_,  # IL 4yr_public
    NA_real_,  # MA 4yr_private_nonprofit
    NA_real_,  # NY 4yr_private_nonprofit
    NA_real_,  # PA 4yr_private_nonprofit
    NA_real_,  # CA 2yr
    NA_real_   # TX 2yr
  ),
  # ---- END PLACEHOLDER VALUES ----
  stringsAsFactors = FALSE
)

# Remove placeholder rows that haven't been filled in yet.
PUBLISHED_RETENTION <- PUBLISHED_RETENTION %>%
  dplyr::filter(!is.na(published_rate))

if (nrow(PUBLISHED_RETENTION) == 0) {
  warning(
    "VALIDATION SKIPPED: No reference values in PUBLISHED_RETENTION.\n",
    "Populate the PUBLISHED_RETENTION tribble in SECTION 5 with values from\n",
    "Appendix Figure A4 of Conzelmann et al. (2023) to enable validation."
  )
} else {
  validation_result <- validate_state_retention(
    computed  = state_retention,
    published = PUBLISHED_RETENTION,
    tolerance = VALIDATION_TOLERANCE_PP / 100   # convert pp to rate units
  )

  n_total  <- nrow(validation_result)
  n_pass   <- sum(validation_result$pass, na.rm = TRUE)
  pass_rate <- n_pass / n_total

  message("\n--- Validation spot-check vs. Appendix Figure A4 ---")
  print(validation_result, n = Inf)
  message(sprintf(
    "\nResult: %d/%d checks pass (%.0f%%)  [threshold: %.0f%%]",
    n_pass, n_total, pass_rate * 100, VALIDATION_MIN_PASS_RATE * 100
  ))

  if (pass_rate < VALIDATION_MIN_PASS_RATE) {
    warning(
      sprintf(
        "VALIDATION WARNING: Only %.0f%% of spot-checks passed (threshold: %.0f%%).\n",
        pass_rate * 100, VALIDATION_MIN_PASS_RATE * 100
      ),
      "Review methodology before trusting the DMV metric in Section 6."
    )
  } else {
    message("VALIDATION PASSED: Methodology confirmed against published paper values.")
  }
}

# =============================================================================
# SECTION 6: DMV COMBINED METRIC
# =============================================================================

message("--- Computing DMV combined metric ---")

# Step 1: Filter to institutions located in DC, MD, or VA.
# inst_geo_full was created in Section 5 with all three data frames joined.
inst_geo_dmv <- inst_geo_full %>%
  dplyr::filter(inst_state %in% DMV_STATES)

# AC2.5: warn if any DMV state has no institutions in the data.
for (s in DMV_STATES) {
  if (!any(inst_geo_dmv$inst_state == s, na.rm = TRUE)) {
    warning(
      "No institutions from ", s, " found in the data. ",
      "Check that inst_meta includes ", s, " institutions and that the ",
      "inst_state column is correctly mapped."
    )
  }
}

# Step 2: Add is_dmv flag -- TRUE if LinkedIn geo maps to any DMV state.
# The crosswalk already resolved each li_geo_id to a single li_state; checking
# li_state %in% DMV_STATES handles multi-state metros (e.g., "Greater Washington
# DC Area") because that geography maps to DC, MD, or VA in the crosswalk.
inst_geo_dmv <- inst_geo_dmv %>%
  dplyr::mutate(is_dmv = !is.na(li_state) & li_state %in% DMV_STATES)

# Step 3: Overall combined DMV retention rate (AC2.1).
dmv_overall <- inst_geo_dmv %>%
  dplyr::summarise(
    n_institutions = dplyr::n_distinct(unitid),
    n_alumni_total = sum(n_alumni, na.rm = TRUE),
    n_alumni_in_dmv = sum(n_alumni[is_dmv], na.rm = TRUE),
    dmv_retention_rate = n_alumni_in_dmv / n_alumni_total
  )

message(sprintf(
  "DMV overall retention rate: %.1f%%  (%d institutions, %d total alumni)",
  dmv_overall$dmv_retention_rate * 100,
  dmv_overall$n_institutions,
  dmv_overall$n_alumni_total
))

# Step 4: DMV retention rate by institution type (AC2.2).
dmv_by_type <- inst_geo_dmv %>%
  dplyr::group_by(inst_type) %>%
  dplyr::summarise(
    n_institutions     = dplyr::n_distinct(unitid),
    n_alumni_total     = sum(n_alumni, na.rm = TRUE),
    n_alumni_in_dmv    = sum(n_alumni[is_dmv], na.rm = TRUE),
    dmv_retention_rate = n_alumni_in_dmv / n_alumni_total,
    .groups = "drop"
  )

# Step 5: Institution-level DMV retention rate (AC2.3).
dmv_by_institution <- inst_geo_dmv %>%
  dplyr::group_by(unitid, inst_name, state = inst_state, inst_type) %>%
  dplyr::summarise(
    n_alumni_total     = sum(n_alumni, na.rm = TRUE),
    n_alumni_in_dmv    = sum(n_alumni[is_dmv], na.rm = TRUE),
    dmv_retention_rate = n_alumni_in_dmv / n_alumni_total,
    .groups = "drop"
  ) %>%
  dplyr::arrange(state, inst_type, dplyr::desc(dmv_retention_rate))

message("DMV metric computed for ", nrow(dmv_by_institution), " institutions.")

# =============================================================================
# SECTION 7: OUTPUT
# =============================================================================

message("--- Writing output files ---")

# AC3.4: Create output directory if it doesn't exist.
if (!dir.exists("output")) {
  dir.create("output", recursive = TRUE, showWarnings = FALSE)
  message("Created output/ directory.")
}

# AC3.1: Write state_retention.csv with exact column contract.
# Column order: state, inst_type, n_institutions, retention_rate, n_alumni_total, n_alumni_in_state
state_retention_out <- state_retention %>%
  dplyr::select(
    state,
    inst_type,
    n_institutions,
    retention_rate,
    n_alumni_total,
    n_alumni_in_state
  )
noRowNamesCSV(state_retention_out, "output/state_retention.csv")
message("Written: output/state_retention.csv  (", nrow(state_retention_out), " rows)")

# AC3.2: Write dmv_retention_by_institution.csv with exact column contract.
# Column order: unitid, inst_name, state, inst_type, dmv_retention_rate, n_alumni_total, n_alumni_in_dmv
dmv_by_institution_out <- dmv_by_institution %>%
  dplyr::select(
    unitid,
    inst_name,
    state,
    inst_type,
    dmv_retention_rate,
    n_alumni_total,
    n_alumni_in_dmv
  )
noRowNamesCSV(dmv_by_institution_out, "output/dmv_retention_by_institution.csv")
message("Written: output/dmv_retention_by_institution.csv  (", nrow(dmv_by_institution_out), " rows)")

# AC3.3: Print formatted summary table to console.
# Shows: DMV combined rate, DMV rate by inst_type, individual DC/MD/VA rates for comparison.

# Individual DC, MD, VA rates by institution type from state_retention.
dmv_state_comparison <- state_retention %>%
  dplyr::filter(state %in% DMV_STATES) %>%
  dplyr::arrange(state, inst_type)

# Overall DC/MD/VA rates (collapsed across institution types) for top-line comparison.
dmv_state_overall <- dmv_state_comparison %>%
  dplyr::group_by(state) %>%
  dplyr::summarise(
    n_alumni_total    = sum(n_alumni_total),
    n_alumni_in_state = sum(n_alumni_in_state),
    retention_rate    = n_alumni_in_state / n_alumni_total,
    .groups = "drop"
  )

cat("\n")
cat("=============================================================\n")
cat("  DMV GRADUATE RETENTION — SUMMARY\n")
cat("=============================================================\n")
cat(sprintf(
  "  Combined DMV retention rate: %5.1f%%  (%d institutions)\n",
  dmv_overall$dmv_retention_rate * 100,
  dmv_overall$n_institutions
))
cat("  Note: combined DMV rate pools DC+MD+VA as one destination.\n")
cat("-------------------------------------------------------------\n")
cat("  Combined DMV rate by institution type:\n")
for (i in seq_len(nrow(dmv_by_type))) {
  cat(sprintf(
    "    %-24s %5.1f%%  (%d institutions)\n",
    dmv_by_type$inst_type[i],
    dmv_by_type$dmv_retention_rate[i] * 100,
    dmv_by_type$n_institutions[i]
  ))
}
cat("-------------------------------------------------------------\n")
cat("  In-state retention by state (for comparison):\n")
cat("  [Overall]\n")
for (i in seq_len(nrow(dmv_state_overall))) {
  cat(sprintf(
    "    %-4s overall:          %5.1f%%\n",
    dmv_state_overall$state[i],
    dmv_state_overall$retention_rate[i] * 100
  ))
}
cat("  [By institution type]\n")
for (i in seq_len(nrow(dmv_state_comparison))) {
  cat(sprintf(
    "    %-4s %-24s %5.1f%%\n",
    dmv_state_comparison$state[i],
    dmv_state_comparison$inst_type[i],
    dmv_state_comparison$retention_rate[i] * 100
  ))
}
cat("=============================================================\n")
cat("\n")

message("--- Script complete ---")
