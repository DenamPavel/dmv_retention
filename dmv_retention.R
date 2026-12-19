# =============================================================================
# SECTION 1: CONFIG
# Edit paths below before running. All other constants are set correctly for
# the Conzelmann et al. (2023) replication.
# =============================================================================

# Paths to locally downloaded ICPSR .dta files.
# Download from openICPSR project 170381, version V4: https://doi.org/10.3886/E170381V4
# inst_geo: CollegeMarketShares_state.dta (institution × destination-state rows)
# inst_meta: InstitutionFile.dta (institution metadata including level and control)
ICPSR_INST_GEO_PATH  <- "Project Data/Data/CollegeMarketShares_state.dta"
ICPSR_INST_META_PATH <- "Project Data/Data/InstitutionFile.dta"

# States that form the combined DMV region.
DMV_STATES <- c("DC", "MD", "VA")

# Tolerance, in percentage points, for the check of each institution's computed
# in-state share against the paper's own pginstate / pginstate_adj values.
VALIDATION_TOLERANCE_PP <- 0.05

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

# Compare each institution's computed in-state share with the paper's published
# share from InstitutionFile.dta. Returns a one-row summary per measure.
# Arguments:
#   inst_retention — one row per institution: unitid, n_alumni_total,
#                    n_alumni_in_state, n_alumni_in_state_adj
#   reference      — one row per institution: unitid, pginstate, pginstate_adj
#                    (percentages, 0–100)
#   tolerance_pp   — maximum allowed absolute difference in percentage points
validate_against_paper <- function(inst_retention, reference, tolerance_pp) {
  joined <- dplyr::inner_join(inst_retention, reference, by = "unitid") %>%
    dplyr::mutate(
      diff_unadj = abs(100 * n_alumni_in_state     / n_alumni_total - pginstate),
      diff_adj   = abs(100 * n_alumni_in_state_adj / n_alumni_total - pginstate_adj)
    )
  data.frame(
    measure     = c("unadjusted vs pginstate", "adjusted vs pginstate_adj"),
    n_checked   = c(sum(!is.na(joined$diff_unadj)), sum(!is.na(joined$diff_adj))),
    n_mismatch  = c(sum(joined$diff_unadj > tolerance_pp, na.rm = TRUE),
                    sum(joined$diff_adj   > tolerance_pp, na.rm = TRUE)),
    max_diff_pp = c(suppressWarnings(max(joined$diff_unadj, na.rm = TRUE)),
                    suppressWarnings(max(joined$diff_adj,   na.rm = TRUE))),
    stringsAsFactors = FALSE
  )
}

# =============================================================================
# SECTION 4: DATA LOADING & VALIDATION
# =============================================================================

# Expected column names for the two data files.
# inst_geo (CollegeMarketShares_state.dta):
#   stabbr         = institution home-state abbreviation
#   geo_stabbr     = destination-state abbreviation (or "UNLOCATED")
#   geo_count_state = alumni from this institution in this destination state. Following
#                    the paper (footnote 20), alumni living in the institution's own or
#                    nearest metro area count toward its home state even when that metro
#                    crosses state lines.
#   geo_count_state_adj = the same count with multi-state metros split across their
#                    states by 2010 population.
#   alum_uscount   = LinkedIn alumni known to live in the US, including those whose
#                    location is unresolved (constant per unitid)
# inst_meta (InstitutionFile.dta):
#   inst_iclevel   = Stata-labelled: "Four or more years" / "At least 2 but less than 4 years"
#   inst_control   = Stata-labelled: "Public" / "Private not-for-profit"
#   pginstate, pginstate_adj = the paper's in-state percentages, used for validation
EXPECTED_COLS_INST_GEO  <- c("unitid", "instnm", "stabbr", "geo_stabbr",
                              "geo_count_state", "geo_count_state_adj", "alum_uscount")
EXPECTED_COLS_INST_META <- c("unitid", "instnm", "stabbr",
                              "inst_iclevel", "inst_control",
                              "pginstate", "pginstate_adj")

# Helper: check that a file exists; stop with an informative error if not.
check_file_exists <- function(path, label) {
  if (!file.exists(path)) {
    stop(
      label, " file not found at: ", path, "\n",
      "Set the correct path in the CONFIG section at the top of this script.\n",
      "Download the data from openICPSR (https://doi.org/10.3886/E170381V4) and see README.md."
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
# home state contribute zero to the retention numerator but still count in the denominator.
inst_missing_home_geo <- inst_geo_full %>%
  dplyr::filter(!is.na(stabbr), !is.na(inst_type), geo_stabbr == stabbr) %>%
  dplyr::filter(geo_count_state == 0) %>%
  dplyr::select(unitid, instnm, inst_state = stabbr) %>%
  dplyr::distinct()

if (nrow(inst_missing_home_geo) > 0) {
  warning(
    nrow(inst_missing_home_geo), " institution(s) have zero alumni counted in their ",
    "home state (home-state geography count is 0):\n",
    paste0(
      "  ", inst_missing_home_geo$instnm, " (", inst_missing_home_geo$inst_state, ")",
      collapse = "\n"
    )
  )
}

# Step 4: Compute institution-level retention numerators and denominators.
# alum_uscount is the total alumni count for the institution (constant across all state rows).
# geo_count_state is the alumni count in the specific destination state (paper's method);
# geo_count_state_adj is the population-adjusted count (sensitivity check).
inst_retention <- inst_geo_full %>%
  dplyr::filter(!is.na(stabbr), !is.na(inst_type), geo_stabbr != "UNLOCATED") %>%
  dplyr::group_by(unitid, inst_name = instnm, inst_state = stabbr, inst_type) %>%
  dplyr::summarise(
    n_alumni_total        = dplyr::first(alum_uscount),
    n_alumni_in_state     = sum(geo_count_state[geo_stabbr == stabbr], na.rm = TRUE),
    n_alumni_in_state_adj = sum(geo_count_state_adj[geo_stabbr == stabbr], na.rm = TRUE),
    .groups = "drop"
  )

# Step 5: Aggregate to state × institution-type level.
state_retention <- inst_retention %>%
  dplyr::group_by(state = inst_state, inst_type) %>%
  dplyr::summarise(
    n_institutions        = dplyr::n(),
    n_alumni_total        = sum(n_alumni_total),
    n_alumni_in_state     = sum(n_alumni_in_state),
    n_alumni_in_state_adj = sum(n_alumni_in_state_adj),
    retention_rate        = n_alumni_in_state / n_alumni_total,
    retention_rate_adj    = n_alumni_in_state_adj / n_alumni_total,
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
# Validation 1: each institution's in-state share vs. the deposit's own values
# ---------------------------------------------------------------------------
# InstitutionFile.dta carries the paper's in-state percentages per institution
# (pginstate, and the population-adjusted pginstate_adj). pginstate is derived from
# the same deposit's state file, so this is an internal-consistency check on the
# formula; Validation 2 below is the check against published figures.

paper_reference <- inst_meta %>%
  haven::zap_labels() %>%
  dplyr::select(unitid, pginstate, pginstate_adj)

validation_result <- validate_against_paper(
  inst_retention = inst_retention,
  reference      = paper_reference,
  tolerance_pp   = VALIDATION_TOLERANCE_PP
)

message("\n--- Validation: institution in-state share vs. paper (InstitutionFile.dta) ---")
print(validation_result)

if (any(validation_result$n_mismatch > 0) || any(validation_result$n_checked == 0)) {
  warning(
    "VALIDATION WARNING: computed in-state shares differ from the paper's values by more ",
    "than ", VALIDATION_TOLERANCE_PP, " pp for some institutions (or none were checked). ",
    "Review methodology before trusting the outputs."
  )
} else {
  message("VALIDATION PASSED: every institution matches the paper's in-state share.")
}

# ---------------------------------------------------------------------------
# Validation 2: state rates vs. the paper's Appendix Figure A4
# ---------------------------------------------------------------------------
# Figure A4 (Upjohn WP 23-393, PDF page 47) prints an integer in-state retention
# percentage for each state, separately for 4-year public (Panel A) and 4-year
# private nonprofit (Panel B) colleges. Values were transcribed by hand from the
# figure on 2026-12-19. The printed values are truncated, not rounded (e.g. MD
# public 55.7% prints as 55), so a state passes when floor(100 * rate) equals the
# printed value. Panel B shows "no data" for WY.
PUBLISHED_A4 <- rbind(
  data.frame(
    inst_type = "4yr_public",
    state = c("AK","AL","AR","AZ","CA","CO","CT","DC","DE","FL","GA","HI","IA","ID",
              "IL","IN","KS","KY","LA","MA","MD","ME","MI","MN","MO","MS","MT","NC",
              "ND","NE","NH","NJ","NM","NV","NY","OH","OK","OR","PA","RI","SC","SD",
              "TN","TX","UT","VA","VT","WA","WI","WV","WY"),
    published_pct = c(62,53,59,57,83,67,50,85,42,75,73,58,49,60,
                      67,55,38,58,66,74,55,65,66,72,66,43,53,69,
                      44,63,45,71,56,70,80,67,59,65,64,54,51,54,
                      71,81,72,47,37,74,62,27,39),
    stringsAsFactors = FALSE
  ),
  data.frame(
    inst_type = "4yr_private_nonprofit",
    state = c("AK","AL","AR","AZ","CA","CO","CT","DC","DE","FL","GA","HI","IA","ID",
              "IL","IN","KS","KY","LA","MA","MD","ME","MI","MN","MO","MS","MT","NC",
              "ND","NE","NH","NJ","NM","NV","NY","OH","OK","OR","PA","RI","SC","SD",
              "TN","TX","UT","VA","VT","WA","WI","WV"),
    published_pct = c(53,48,46,46,72,56,49,45,70,51,51,42,46,37,
                      64,45,43,59,42,47,36,31,70,70,49,50,50,49,
                      54,49,30,64,22,38,63,60,56,54,52,23,56,56,
                      54,72,35,30,18,62,62,27),
    stringsAsFactors = FALSE
  )
)

a4_check <- PUBLISHED_A4 %>%
  dplyr::left_join(state_retention, by = c("state", "inst_type")) %>%
  dplyr::mutate(
    computed_pct = 100 * retention_rate,
    pass         = !is.na(computed_pct) & floor(computed_pct) == published_pct
  )

message(sprintf(
  "\n--- Validation: state rates vs. Appendix Figure A4 ---\n%d of %d state values match",
  sum(a4_check$pass), nrow(a4_check)
))
if (!all(a4_check$pass)) {
  print(a4_check[!a4_check$pass, c("inst_type", "state", "published_pct", "computed_pct")])
  warning(
    "VALIDATION WARNING: ", sum(!a4_check$pass), " state rate(s) do not match ",
    "Appendix Figure A4. Review methodology before trusting the outputs."
  )
} else {
  message("VALIDATION PASSED: every state rate matches Appendix Figure A4.")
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
    n_alumni_total      = dplyr::first(alum_uscount),
    n_alumni_in_dmv     = sum(geo_count_state[is_dmv], na.rm = TRUE),
    n_alumni_in_dmv_adj = sum(geo_count_state_adj[is_dmv], na.rm = TRUE),
    .groups = "drop"
  )

dmv_overall <- dmv_inst_summary %>%
  dplyr::summarise(
    n_institutions         = dplyr::n(),
    n_alumni_total         = sum(n_alumni_total),
    n_alumni_in_dmv        = sum(n_alumni_in_dmv),
    n_alumni_in_dmv_adj    = sum(n_alumni_in_dmv_adj),
    dmv_retention_rate     = n_alumni_in_dmv / n_alumni_total,
    dmv_retention_rate_adj = n_alumni_in_dmv_adj / n_alumni_total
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
    n_institutions         = dplyr::n(),
    n_alumni_total         = sum(n_alumni_total),
    n_alumni_in_dmv        = sum(n_alumni_in_dmv),
    n_alumni_in_dmv_adj    = sum(n_alumni_in_dmv_adj),
    dmv_retention_rate     = n_alumni_in_dmv / n_alumni_total,
    dmv_retention_rate_adj = n_alumni_in_dmv_adj / n_alumni_total,
    .groups = "drop"
  )

# Step 5: Institution-level DMV retention rate (AC2.3).
dmv_by_institution <- dmv_inst_summary %>%
  dplyr::mutate(
    dmv_retention_rate     = n_alumni_in_dmv / n_alumni_total,
    dmv_retention_rate_adj = n_alumni_in_dmv_adj / n_alumni_total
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
# Column order: the original six columns, then the population-adjusted pair.
state_retention_out <- state_retention %>%
  dplyr::select(
    state,
    inst_type,
    n_institutions,
    retention_rate,
    n_alumni_total,
    n_alumni_in_state,
    retention_rate_adj,
    n_alumni_in_state_adj
  )
noRowNamesCSV(state_retention_out, "output/state_retention.csv")
message("Written: output/state_retention.csv  (", nrow(state_retention_out), " rows)")

# AC3.2: Write dmv_retention_by_institution.csv with exact column contract.
# Column order: the original seven columns, then the population-adjusted pair.
dmv_by_institution_out <- dmv_by_institution %>%
  dplyr::select(
    unitid,
    inst_name,
    state,
    inst_type,
    dmv_retention_rate,
    n_alumni_total,
    n_alumni_in_dmv,
    dmv_retention_rate_adj,
    n_alumni_in_dmv_adj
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
    n_alumni_total        = sum(n_alumni_total),
    n_alumni_in_state     = sum(n_alumni_in_state),
    n_alumni_in_state_adj = sum(n_alumni_in_state_adj),
    retention_rate        = n_alumni_in_state / n_alumni_total,
    retention_rate_adj    = n_alumni_in_state_adj / n_alumni_total,
    .groups = "drop"
  )

cat("\n")
cat("=============================================================\n")
cat("  DMV GRADUATE RETENTION — SUMMARY\n")
cat("=============================================================\n")
cat(sprintf(
  "  Combined DMV retention rate: %5.1f%%  (adjusted %5.1f%%; %d institutions)\n",
  dmv_overall$dmv_retention_rate * 100,
  dmv_overall$dmv_retention_rate_adj * 100,
  dmv_overall$n_institutions
))
cat("  Note: combined DMV rate pools DC+MD+VA as one destination.\n")
cat("  'adjusted' splits multi-state metro areas across states by population.\n")
cat("-------------------------------------------------------------\n")
cat("  Combined DMV rate by institution type:\n")
for (i in seq_len(nrow(dmv_by_type))) {
  cat(sprintf(
    "    %-24s %5.1f%%  (adjusted %5.1f%%; %d institutions)\n",
    dmv_by_type$inst_type[i],
    dmv_by_type$dmv_retention_rate[i] * 100,
    dmv_by_type$dmv_retention_rate_adj[i] * 100,
    dmv_by_type$n_institutions[i]
  ))
}
cat("-------------------------------------------------------------\n")
cat("  In-state retention by state (for comparison):\n")
cat("  [Overall]\n")
for (i in seq_len(nrow(dmv_state_overall))) {
  cat(sprintf(
    "    %-4s overall:          %5.1f%%  (adjusted %5.1f%%)\n",
    dmv_state_overall$state[i],
    dmv_state_overall$retention_rate[i] * 100,
    dmv_state_overall$retention_rate_adj[i] * 100
  ))
}
cat("  [By institution type]\n")
for (i in seq_len(nrow(dmv_state_comparison))) {
  cat(sprintf(
    "    %-4s %-24s %5.1f%%  (adjusted %5.1f%%)\n",
    dmv_state_comparison$state[i],
    dmv_state_comparison$inst_type[i],
    dmv_state_comparison$retention_rate[i] * 100,
    dmv_state_comparison$retention_rate_adj[i] * 100
  ))
}
cat("=============================================================\n")
cat("\n")

message("--- Script complete ---")
