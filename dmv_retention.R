# =============================================================================
# SECTION 1: CONFIG
# Edit paths below before running. All other constants are set correctly for
# the Conzelmann et al. (2023) replication.
# =============================================================================

# Paths to locally downloaded ICPSR .dta files.
# Download from: https://www.icpsr.umich.edu/web/ICPSR/studies/38762
# inst_geo: CollegeMarketShares_state.dta (institution × destination-state rows)
# inst_meta: InstitutionFile.dta (institution metadata including level and control)
ICPSR_INST_GEO_PATH  <- "Project Data/Data/CollegeMarketShares_state.dta"
ICPSR_INST_META_PATH <- "Project Data/Data/InstitutionFile.dta"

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

# Expected column names for the two data files.
# inst_geo (CollegeMarketShares_state.dta):
#   stabbr         = institution home-state abbreviation
#   geo_stabbr     = destination-state abbreviation (or "UNLOCATED")
#   geo_count_state = alumni from this institution in this destination state
#   alum_uscount   = total US-located alumni for the institution (constant per unitid)
# inst_meta (InstitutionFile.dta):
#   inst_iclevel   = Stata-labelled: "Four or more years" / "At least 2 but less than 4 years"
#   inst_control   = Stata-labelled: "Public" / "Private not-for-profit"
EXPECTED_COLS_INST_GEO  <- c("unitid", "instnm", "stabbr",
                              "geo_stabbr", "geo_count_state", "alum_uscount")
EXPECTED_COLS_INST_META <- c("unitid", "instnm", "stabbr",
                              "inst_iclevel", "inst_control")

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

# Load inst_geo: CollegeMarketShares_state.dta
# One row per institution × destination-state pair (52 states + UNLOCATED = 53 rows/institution).
check_file_exists(ICPSR_INST_GEO_PATH, "inst_geo")
inst_geo <- haven::read_dta(ICPSR_INST_GEO_PATH)
check_cols_present(inst_geo, EXPECTED_COLS_INST_GEO, "inst_geo")
message("inst_geo loaded: ", nrow(inst_geo), " rows, ", ncol(inst_geo), " columns")
message("  Columns: ", paste(colnames(inst_geo), collapse = ", "))

# Load inst_meta: InstitutionFile.dta (institution-level metadata)
check_file_exists(ICPSR_INST_META_PATH, "inst_meta")
inst_meta <- haven::read_dta(ICPSR_INST_META_PATH)
check_cols_present(inst_meta, EXPECTED_COLS_INST_META, "inst_meta")
message("inst_meta loaded: ", nrow(inst_meta), " rows, ", ncol(inst_meta), " columns")
message("  Columns: ", paste(colnames(inst_meta), collapse = ", "))

# Plausibility checks: warn if row counts are far outside expected ranges
# inst_geo: ~2,832 institutions × ~53 destination rows → expect 50,000–200,000 rows
if (nrow(inst_geo) < 50000 || nrow(inst_geo) > 200000) {
  warning("inst_geo row count (", nrow(inst_geo), ") is outside expected range 50,000–200,000.")
}
# inst_meta: ~2,832 institutions → expect 1,000–5,000 rows
if (nrow(inst_meta) < 1000 || nrow(inst_meta) > 5000) {
  warning("inst_meta row count (", nrow(inst_meta), ") is outside expected range 1,000–5,000.")
}

message("--- Data loading complete ---")

# =============================================================================
# SECTION 5: STATE RETENTION COMPUTATION
# =============================================================================

message("--- Computing state retention rates ---")

# Step 1: Derive inst_type from inst_iclevel and inst_control.
# InstitutionFile uses Stata-labelled vectors; as_factor() converts to R factors.
# Actual labels observed in data:
#   inst_iclevel: "Four or more years" | "At least 2 but less than 4 years"
#   inst_control: "Public" | "Private not-for-profit"
inst_meta_clean <- inst_meta %>%
  haven::as_factor() %>%
  dplyr::mutate(
    iclevel = as.character(inst_iclevel),
    control = as.character(inst_control),
    inst_type = dplyr::case_when(
      iclevel == "Four or more years" & control == "Public"
        ~ "4yr_public",
      iclevel == "Four or more years" & control == "Private not-for-profit"
        ~ "4yr_private_nonprofit",
      grepl("2 but less than 4", iclevel, fixed = FALSE)
        ~ "2yr",
      TRUE ~ paste(iclevel, control)   # surface any unexpected combinations
    )
  ) %>%
  dplyr::select(unitid, inst_type)

# Verify all three expected institution types are present.
actual_types <- sort(unique(inst_meta_clean$inst_type))
expected_types <- sort(c("4yr_public", "4yr_private_nonprofit", "2yr"))
if (!all(expected_types %in% actual_types)) {
  warning(
    "Not all expected institution types found after recode.\n",
    "Expected: ", paste(expected_types, collapse = ", "), "\n",
    "Actual:   ", paste(actual_types,   collapse = ", "), "\n",
    "Update the case_when() in SECTION 5 to match the actual Stata labels."
  )
}

# Step 2: Join inst_geo (state file) with inst_meta to get inst_type per institution.
# The state file already contains stabbr (inst home state) and geo_stabbr (dest state).
# No crosswalk join is needed — geo_stabbr is the direct destination-state code.
inst_geo_full <- inst_geo %>%
  dplyr::left_join(inst_meta_clean, by = "unitid")

# Step 3: Identify institutions with zero home-state alumni (AC1.4).
# In the state-level file, every state is present for every institution (with 0 counts
# when no tracked alumni reside there). Institutions with geo_count_state == 0 for their
# home state are excluded from the retention numerator but still contribute to the denominator.
inst_missing_home_geo <- inst_geo_full %>%
  dplyr::filter(!is.na(stabbr), !is.na(inst_type), geo_stabbr == stabbr) %>%
  dplyr::filter(geo_count_state == 0) %>%
  dplyr::select(unitid, instnm, inst_state = stabbr) %>%
  dplyr::distinct()

if (nrow(inst_missing_home_geo) > 0) {
  warning(
    nrow(inst_missing_home_geo), " institution(s) have no home-state geography in their ",
    "top-15 LinkedIn geos and are excluded from the retention numerator:\n",
    paste0(
      "  ", inst_missing_home_geo$instnm, " (", inst_missing_home_geo$inst_state, ")",
      collapse = "\n"
    )
  )
}

# Step 4: Compute institution-level retention numerators and denominators.
# alum_uscount is the total alumni count for the institution (constant across all state rows).
# geo_count_state is the alumni count in the specific destination state.
inst_retention <- inst_geo_full %>%
  dplyr::filter(!is.na(stabbr), !is.na(inst_type), geo_stabbr != "UNLOCATED") %>%
  dplyr::group_by(unitid, inst_name = instnm, inst_state = stabbr, inst_type) %>%
  dplyr::summarise(
    n_alumni_total    = dplyr::first(alum_uscount),
    n_alumni_in_state = sum(geo_count_state[geo_stabbr == stabbr], na.rm = TRUE),
    .groups = "drop"
  )

# Step 5: Aggregate to state × institution-type level.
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

message("State retention computed for ", nrow(state_retention), " state x inst_type rows.")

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
# inst_geo_full was built in Section 5: state file joined with inst_meta for inst_type.
# stabbr = institution home state; geo_stabbr = destination state.
inst_geo_dmv <- inst_geo_full %>%
  dplyr::filter(stabbr %in% DMV_STATES, !is.na(inst_type),
                geo_stabbr != "UNLOCATED")

# AC2.5: warn if any DMV state has no institutions in the data.
for (s in DMV_STATES) {
  if (!any(inst_geo_dmv$stabbr == s, na.rm = TRUE)) {
    warning(
      "No institutions from ", s, " found in the data. ",
      "Check that inst_meta includes ", s, " institutions and that the ",
      "stabbr column is correctly mapped."
    )
  }
}

# Step 2: Add is_dmv flag — TRUE if the destination state is DC, MD, or VA.
# geo_stabbr is the state-level destination resolved from the LinkedIn state file;
# this correctly handles the DC/MD/VA region regardless of which specific state
# an alumnus is coded to within the broader metro area (AC2.4).
inst_geo_dmv <- inst_geo_dmv %>%
  dplyr::mutate(is_dmv = geo_stabbr %in% DMV_STATES)

# Step 3: Overall combined DMV retention rate (AC2.1).
# alum_uscount is the same for all rows per institution; use first() to avoid double-counting.
# Aggregate to institution level first, then sum across all DMV institutions.
dmv_inst_summary <- inst_geo_dmv %>%
  dplyr::group_by(unitid, inst_name = instnm, state = stabbr, inst_type) %>%
  dplyr::summarise(
    n_alumni_total  = dplyr::first(alum_uscount),
    n_alumni_in_dmv = sum(geo_count_state[is_dmv], na.rm = TRUE),
    .groups = "drop"
  )

dmv_overall <- dmv_inst_summary %>%
  dplyr::summarise(
    n_institutions     = dplyr::n(),
    n_alumni_total     = sum(n_alumni_total),
    n_alumni_in_dmv    = sum(n_alumni_in_dmv),
    dmv_retention_rate = n_alumni_in_dmv / n_alumni_total
  )

message(sprintf(
  "DMV overall retention rate: %.1f%%  (%d institutions, %d total alumni)",
  dmv_overall$dmv_retention_rate * 100,
  dmv_overall$n_institutions,
  dmv_overall$n_alumni_total
))

# Step 4: DMV retention rate by institution type (AC2.2).
dmv_by_type <- dmv_inst_summary %>%
  dplyr::group_by(inst_type) %>%
  dplyr::summarise(
    n_institutions     = dplyr::n(),
    n_alumni_total     = sum(n_alumni_total),
    n_alumni_in_dmv    = sum(n_alumni_in_dmv),
    dmv_retention_rate = n_alumni_in_dmv / n_alumni_total,
    .groups = "drop"
  )

# Step 5: Institution-level DMV retention rate (AC2.3).
dmv_by_institution <- dmv_inst_summary %>%
  dplyr::mutate(dmv_retention_rate = n_alumni_in_dmv / n_alumni_total) %>%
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
