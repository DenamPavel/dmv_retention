# DMV Graduate Retention Implementation Plan

**Goal:** Implement Section 7 (OUTPUT) — create the output directory if needed, write both
CSV files with the exact column contracts, and print a formatted summary table to the console.

**Architecture:** `dir.create()` guard → `noRowNamesCSV()` for each CSV → formatted console
summary table using `cat()` / `message()`.

**Tech Stack:** R 4.5.1, base R (write.csv, dir.create), dplyr (select for column ordering)

**Scope:** 5 phases from original design (phases 1–5)

**Codebase verified:** 2026-03-02

---

## Acceptance Criteria Coverage

### dmv-retention.AC3: Clean R output

- **dmv-retention.AC3.1 Success:** `output/state_retention.csv` is written with columns:
  `state`, `inst_type`, `n_institutions`, `retention_rate`, `n_alumni_total`,
  `n_alumni_in_state`
- **dmv-retention.AC3.2 Success:** `output/dmv_retention_by_institution.csv` is written with
  columns: `unitid`, `inst_name`, `state`, `inst_type`, `dmv_retention_rate`,
  `n_alumni_total`, `n_alumni_in_dmv`
- **dmv-retention.AC3.3 Success:** A summary table is printed to the console showing: DMV
  combined rate overall, DMV combined rate by institution type, and individual DC/MD/VA
  retention rates for comparison
- **dmv-retention.AC3.4 Failure:** Script creates the `output/` directory if it doesn't
  exist — no failure due to missing output directory

---

## Implementation Notes

**Column ordering:** The design contracts specify a particular column order (e.g., AC3.1 lists
`retention_rate` before `n_alumni_total`). Use `dplyr::select()` to enforce the exact order
before writing.

**noRowNamesCSV():** Defined in SECTION 3 (HELPERS) as `function(x, file)` calling
`write.csv(x, file, row.names = FALSE, na = "")`. Use this for all CSV output.

**Summary table:** The console output should be readable at a glance — use `sprintf()` to
format percentages to one decimal place. Show: (1) combined DMV rate overall, (2) combined
DMV rate by institution type, (3) individual DC/MD/VA overall rates for comparison, and (4)
individual DC/MD/VA rates broken down by institution type — giving the fullest picture of
how the combined DMV rate compares to each state alone.

---

<!-- START_TASK_1 -->
### Task 1: Implement Section 7 — output CSVs and summary table

**Verifies:** dmv-retention.AC3.1, dmv-retention.AC3.2, dmv-retention.AC3.3, dmv-retention.AC3.4

**Files:**
- Modify: `dmv_retention.R` — replace `# Implemented in Phase 5` in SECTION 7 with the
  code below

**Step 1: Replace the SECTION 7 placeholder**

Open `dmv_retention.R`. Find:

```r
# =============================================================================
# SECTION 7: OUTPUT
# =============================================================================

# Implemented in Phase 5
```

Replace the `# Implemented in Phase 5` comment with:

```r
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
```

**Step 2: Verify the script parses**

```bash
Rscript -e 'parse(file="dmv_retention.R")'
```

Expected: No output (clean exit).

**Step 3: Verify AC3.4 — output directory creation**

Run the script with placeholder data paths (which will fail at data loading but after the
output dir check is unreachable). Instead, test the dir creation directly:

```bash
# Remove output dir temporarily, verify it gets recreated
rm -rf output
Rscript -e '
  if (!dir.exists("output")) {
    dir.create("output", recursive = TRUE, showWarnings = FALSE)
    message("Created output/ directory.")
  }
  stopifnot(dir.exists("output"))
  message("AC3.4 PASS: output/ directory created successfully.")
'
```

Expected output:
```
Created output/ directory.
AC3.4 PASS: output/ directory created successfully.
```

**Step 4: Verify CLAUDE.md is still accurate**

Open `CLAUDE.md`. Check that the script structure section matches the actual `dmv_retention.R`:

```bash
grep "^  Section" CLAUDE.md
```

Expected: 7 entries matching SECTION 1 through SECTION 7. If the section names or count
diverged during implementation, update CLAUDE.md to match the final script. Also update
`_Last updated:` to today's date.

**Step 5: Commit**

```bash
git add dmv_retention.R
git commit -m "feat: implement output section — CSVs and summary table (Section 7)"
```
<!-- END_TASK_1 -->
