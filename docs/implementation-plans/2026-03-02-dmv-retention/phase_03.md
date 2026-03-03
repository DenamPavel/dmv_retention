# DMV Graduate Retention Implementation Plan

**Goal:** Implement Section 5 (STATE RETENTION COMPUTATION) — join all three data frames,
compute in-state retention rates by state and institution type, warn on missing home-state
geos, and validate against paper's published Appendix Figure A4 values.

**Architecture:** inst_geo LEFT JOIN inst_meta (on unitid) → join crosswalk (on li_geo_id) →
flag home-state matches → summarise retention rates by (state, inst_type) → validate against
hardcoded paper reference values using validate_state_retention() helper.

**Tech Stack:** R 4.5.1, dplyr, haven::as_factor()

**Scope:** 5 phases from original design (phases 1–5)

**Codebase verified:** 2026-03-02

---

## Acceptance Criteria Coverage

### dmv-retention.AC1: State-level retention rates replicate the paper

- **dmv-retention.AC1.1 Success:** Computed in-state retention rates for all 50 states + DC
  match the paper's Appendix Figure A4 published values within ±2 percentage points for ≥80%
  of the spot-check set
- **dmv-retention.AC1.2 Success:** Rates are computed separately for 4-year public, 4-year
  private non-profit, and 2-year institutions (matching Figure A4's institution-type breakdown)
- **dmv-retention.AC1.3 Success:** All 50 states + DC appear in the output (states with very
  few institutions may have high uncertainty but are still reported)
- **dmv-retention.AC1.4 Edge:** Institutions whose home-state geography is absent from their
  top-15 geos are excluded from the retention numerator and logged with a warning — they are
  not counted as zero

---

## Implementation Notes

**Institution type conversion:** `haven::read_dta()` returns Stata value-labelled columns as
`labelled` class vectors. Call `haven::as_factor()` on `inst_meta` after loading to convert
labelled columns to R factors with the Stata label text as levels. Then use
`as.character()` to get plain strings for grouping. The target values are `"4yr_public"`,
`"4yr_private_nonprofit"`, and `"2yr"` — but the actual Stata labels may differ (e.g.,
`"4-year public"` or `"Public 4-year"`). Inspect the actual labels in the data and add a
`recode()` step if needed (see Task 1, Step 3).

**Crosswalk join:** The crosswalk maps `li_geo_id` to a state. After joining, each row in
`inst_geo` will have a `li_state` column (the state the LinkedIn geography represents). A
home-state match is `li_state == inst_state`.

**Missing home-state geo (AC1.4):** After the join, some institutions will have no rows where
`li_state == inst_state`. These institutions contribute to the denominator (total alumni) but
not the numerator (in-state alumni). A `warning()` is logged per institution, not per row.

**Appendix Figure A4 reference values:** The paper's published values are not accessible
without downloading the paper or its appendix. Task 2 includes a placeholder data frame that
the implementer MUST populate by looking up values from the published paper before the
validation will work. See Task 2 for instructions.

**dplyr convention from reference codebase:** Use `summarise()` (British spelling) with
`.groups = "drop"` to suppress the grouping warning, consistent with Investability_v2.R.

---

<!-- START_SUBCOMPONENT_A (tasks 1-2) -->

<!-- START_TASK_1 -->
### Task 1: Implement Section 5 — state retention rates

**Verifies:** dmv-retention.AC1.2, dmv-retention.AC1.3, dmv-retention.AC1.4

**Files:**
- Modify: `dmv_retention.R` — replace the `# Implemented in Phase 3` comment in SECTION 5
  with the code below

**Step 1: Replace the SECTION 5 placeholder**

Open `dmv_retention.R`. Find:

```r
# =============================================================================
# SECTION 5: STATE RETENTION COMPUTATION
# =============================================================================

# Implemented in Phase 3
```

Replace the `# Implemented in Phase 3` comment with:

```r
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
```

**Step 2: Verify the script still parses**

```bash
Rscript -e 'parse(file="dmv_retention.R")'
```

Expected: No output (clean exit).

**Step 3: Inspect institution type labels with real data**

After Phase 2 data is available, run this one-off check before running the full script:

```r
# Run interactively to see actual Stata labels in your data:
library(haven)
inst_meta <- haven::read_dta("data/YOUR_INST_META_FILE.dta")
inst_meta_f <- haven::as_factor(inst_meta)
print(unique(inst_meta_f$inst_type))
```

Compare the output to the `recode()` keys in SECTION 5. Update the keys if they differ.

**Step 4: Commit**

```bash
git add dmv_retention.R
git commit -m "feat: implement state retention rate computation (Section 5)"
```
<!-- END_TASK_1 -->

<!-- START_TASK_2 -->
### Task 2: Implement validate_state_retention() and run spot-check

**Verifies:** dmv-retention.AC1.1

**Files:**
- Modify: `dmv_retention.R` — replace the `validate_state_retention()` stub in SECTION 3
  (HELPERS) and add a validation call at the end of SECTION 5

**Step 1: Look up Appendix Figure A4 reference values from the paper**

Before writing code, you must obtain reference values from the paper. Open the published
paper:

> Conzelmann et al. (2023). "Grads on the Go." *Journal of Policy Analysis and Management.*
> DOI: 10.1002/pam.22524

Navigate to Appendix Figure A4. It shows state-level in-state retention rates by institution
type (4-year public, 4-year private non-profit, 2-year). Read off values for at least 10
states spanning different retention levels. These become the `PUBLISHED_RETENTION` data
frame below.

**Step 2: Replace the validate_state_retention() stub**

Open `dmv_retention.R`. Find:

```r
validate_state_retention <- function(computed, published, tolerance) {
  # Placeholder — implemented in Phase 3
  stop("validate_state_retention() not yet implemented")
}
```

Replace with:

```r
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
```

**Step 3: Add the hardcoded reference values and validation call to SECTION 5**

At the end of SECTION 5 (after the `message("State retention computed...")` line), add:

```r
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
```

**Step 4: Verify the script still parses**

```bash
Rscript -e 'parse(file="dmv_retention.R")'
```

Expected: No output (clean exit).

**Step 5: Hard gate — confirm validation actually ran**

**This task is NOT complete until PUBLISHED_RETENTION contains real values and the
validation prints a PASS/FAIL result (not "VALIDATION SKIPPED").**

After populating PUBLISHED_RETENTION with real values from Appendix Figure A4 and running
the full script with real ICPSR data, check the output:

```bash
Rscript dmv_retention.R 2>&1 | grep -E "Result:|VALIDATION"
```

Required output (exact wording may vary, but must contain "Result:" with counts):
```
--- Validation spot-check vs. Appendix Figure A4 ---
Result: X/Y checks pass (NN%)  [threshold: 80%]
VALIDATION PASSED: Methodology confirmed against published paper values.
```

If the output contains `VALIDATION SKIPPED` instead of `Result:`, the task is not complete.
Go back to Step 1 and populate the `PUBLISHED_RETENTION` data frame with real values.

If fewer than 80% of checks pass, review the methodology (institution type recode,
crosswalk join, home-state matching) before proceeding to Phase 4.

**Step 6: Commit**

```bash
git add dmv_retention.R
git commit -m "feat: implement validate_state_retention() and Appendix A4 spot-check"
```
<!-- END_TASK_2 -->

<!-- END_SUBCOMPONENT_A -->
