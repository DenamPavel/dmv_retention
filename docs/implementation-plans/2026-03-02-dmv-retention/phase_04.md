# DMV Graduate Retention Implementation Plan

**Goal:** Implement Section 6 (DMV COMBINED METRIC) — filter to DMV institutions, compute the
combined DC+MD+VA retention rate overall, by institution type, and at the institution level.

**Architecture:** Filter `inst_geo_full` to institutions where `inst_state %in% DMV_STATES` →
add `is_dmv` flag (`li_state %in% DMV_STATES`) → summarise at three granularities: overall,
inst_type, and institution-level.

**Tech Stack:** R 4.5.1, dplyr

**Scope:** 5 phases from original design (phases 1–5)

**Codebase verified:** 2026-03-02

---

## Acceptance Criteria Coverage

### dmv-retention.AC2: Combined DMV retention rate is computed correctly

- **dmv-retention.AC2.1 Success:** A single combined DMV retention rate is produced = alumni
  from DC/MD/VA institutions residing in any DMV geography ÷ all alumni from DC/MD/VA
  institutions
- **dmv-retention.AC2.2 Success:** DMV combined rate is computed by institution type (4-year
  public, 4-year private non-profit, 2-year)
- **dmv-retention.AC2.3 Success:** Institution-level breakdown is produced showing each
  DC/MD/VA institution's individual retention rate into the DMV region
- **dmv-retention.AC2.4 Edge:** Any LinkedIn geography whose CBSA maps to DC, MD, or VA is
  counted as DMV-retained — including multi-state metro geographies like "Greater Washington
  DC Area"
- **dmv-retention.AC2.5 Failure:** Script produces an informative warning if no institutions
  from a given DMV state (DC, MD, or VA) are found in the data

---

## Implementation Notes

**Input from Phase 3:** `inst_geo_full` is the fully joined data frame with columns `unitid`,
`inst_name`, `inst_state`, `inst_type`, `li_geo_id`, `n_alumni`, `li_state`. It is created in
Section 5 and available for Section 6.

**`is_dmv` flag:** A LinkedIn geography is DMV-retained if `li_state %in% DMV_STATES`. This
correctly handles multi-state metro areas like "Greater Washington DC Area" because the
crosswalk maps that geography's `li_geo_id` to one of DC, MD, or VA — which is in
`DMV_STATES`. No special case is needed (AC2.4).

**Formula:** For all DMV institutions combined: `sum(n_alumni where is_dmv) / sum(n_alumni)`,
where the filter applies to the institution (inst_state in DMV_STATES), not the LinkedIn geo.
Alumni in non-DMV geos from DMV institutions still contribute to the denominator.

---

<!-- START_TASK_1 -->
### Task 1: Implement Section 6 — DMV combined metric

**Verifies:** dmv-retention.AC2.1, dmv-retention.AC2.2, dmv-retention.AC2.3, dmv-retention.AC2.4, dmv-retention.AC2.5

**Files:**
- Modify: `dmv_retention.R` — replace `# Implemented in Phase 4` in SECTION 6 with the
  code below

**Step 1: Replace the SECTION 6 placeholder**

Open `dmv_retention.R`. Find:

```r
# =============================================================================
# SECTION 6: DMV COMBINED METRIC
# =============================================================================

# Implemented in Phase 4
```

Replace the `# Implemented in Phase 4` comment with:

```r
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

# Step 2: Add is_dmv flag — TRUE if the LinkedIn geography maps to any DMV state.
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
```

**Step 2: Verify the script still parses**

```bash
Rscript -e 'parse(file="dmv_retention.R")'
```

Expected: No output (clean exit).

**Step 3: Commit**

```bash
git add dmv_retention.R
git commit -m "feat: implement DMV combined retention metric (Section 6)"
```
<!-- END_TASK_1 -->
