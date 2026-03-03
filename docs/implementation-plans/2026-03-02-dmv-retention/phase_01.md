# DMV Graduate Retention Implementation Plan

**Goal:** Initialize project structure with skeleton R script and all supporting documentation files.

**Architecture:** Pure infrastructure phase — create all project files, establish conventions borrowed from Investability_v2.R (CONFIG block, section headers, noRowNamesCSV helper stub), and verify the skeleton parses cleanly.

**Tech Stack:** R 4.5.1, haven, dplyr

**Scope:** 5 phases from original design (phases 1–5)

**Codebase verified:** 2026-03-02

---

## Acceptance Criteria Coverage

**Verifies: None** — This is a project setup phase. No acceptance criteria are verified here.

---

<!-- START_TASK_1 -->
### Task 1: Create supporting project files

**Files:**
- Create: `CLAUDE.md`
- Create: `.gitignore`
- Create: `.Renviron.example`
- Create: `README.md`
- Create: `output/.gitkeep`

**Step 1: Create `CLAUDE.md`**

```markdown
# DMV Graduate Retention — CLAUDE.md

_Last updated: 2026-03-02_

## Purpose

This project replicates state-level graduate retention rates from Conzelmann et al. (2023)
"Grads on the Go" using the publicly available ICPSR dataset, then extends the analysis to
compute a combined DC+MD+VA (DMV) retention rate.

The single R script (`dmv_retention.R`) reads locally downloaded `.dta` files, validates the
data structure, computes retention rates, and writes two CSV outputs.

## Data Sources

All data files are downloaded manually from ICPSR and stored in `data/` (excluded from git).

- `inst_geo` — one row per institution × LinkedIn geography pair; fields: `unitid`,
  `li_geo_id`, `n_alumni` (count), share. Approximately 2,600 institutions × up to 15 geos.
- `crosswalk` — LinkedIn geography → CBSA → state mapping; approximately 278 rows.
- `inst_meta` — institution metadata: `unitid`, institution name, state, institution type.

See `README.md` for ICPSR download instructions and exact file paths.

## Script Structure

```
dmv_retention.R
  Section 1: CONFIG       — all user-configurable paths and constants
  Section 2: LIBRARIES    — library() calls
  Section 3: HELPERS      — noRowNamesCSV() and validate_state_retention()
  Section 4: DATA LOADING — load and validate inst_geo, crosswalk, inst_meta
  Section 5: STATE RETENTION — compute state-level in-state retention rates
  Section 6: DMV METRIC   — compute combined DC+MD+VA retention rate
  Section 7: OUTPUT       — write CSVs, print summary table
```

## Output Contracts

### `output/state_retention.csv`
| Column | Type | Description |
|--------|------|-------------|
| `state` | character | 2-letter state abbreviation or "DC" |
| `inst_type` | character | "4yr_public", "4yr_private_nonprofit", "2yr" |
| `n_institutions` | integer | Number of institutions contributing to rate |
| `retention_rate` | numeric | In-state retention rate (0–1) |
| `n_alumni_total` | integer | Total LinkedIn alumni across all geos |
| `n_alumni_in_state` | integer | Alumni in home-state geos |

### `output/dmv_retention_by_institution.csv`
| Column | Type | Description |
|--------|------|-------------|
| `unitid` | integer | IPEDS institution identifier |
| `inst_name` | character | Institution name |
| `state` | character | DC, MD, or VA |
| `inst_type` | character | "4yr_public", "4yr_private_nonprofit", "2yr" |
| `dmv_retention_rate` | numeric | Share of alumni in any DMV geo (0–1) |
| `n_alumni_total` | integer | Total LinkedIn alumni |
| `n_alumni_in_dmv` | integer | Alumni in DMV geos |

## Known Gotchas

- **Top-15 cap:** ICPSR only includes the 15 most common alumni locations per institution.
  Institutions whose home metro falls outside the top 15 are excluded from the retention
  numerator (not counted as zero). A warning is logged for each such institution.
- **Multi-state metros:** LinkedIn geographies like "Greater Washington DC Area" span DC, MD,
  and VA. Any geo whose CBSA maps to any DMV state is counted as DMV-retained.
- **Retention formula:** numerator = alumni from institution i in target geography G;
  denominator = all alumni from institution i across all observed geos.
- **Institution types:** "4yr_public", "4yr_private_nonprofit", "2yr" — must match exactly
  throughout script and in outputs.
- **haven encoding:** The ICPSR .dta files use Stata 14+ format; encoding is auto-detected.
  If you encounter garbled text in string columns, check the Stata version of the source file.
```

**Step 2: Create `.gitignore`**

```
# ICPSR data files — download manually, never commit
data/

# R environment with credentials (none needed for this project, but exclude by convention)
.Renviron

# R session artifacts
.Rhistory
.RData
.Rproj.user/

# OS artifacts
.DS_Store
```

**Step 3: Create `.Renviron.example`**

```
# .Renviron.example — template for environment variables
# No credentials are required for this project.
# Copy this file to .Renviron if you need to add any local overrides.
#
# Example (not used):
# SOME_API_KEY=your_key_here
```

**Step 4: Create `README.md`**

```markdown
# DMV Graduate Retention

Replicates state-level graduate retention rates from Conzelmann et al. (2023) "Grads on the Go"
and extends the analysis to a combined DC+MD+VA region.

## Data Setup (one-time)

1. Go to [ICPSR Study 38762](https://www.icpsr.umich.edu/web/ICPSR/studies/38762) and download
   the dataset (free, requires free ICPSR account).
2. Create a `data/` directory at the project root: `mkdir data`
3. Extract the downloaded archive into `data/`. You need three `.dta` files:
   - The institution × geography file (set `ICPSR_INST_GEO_PATH` in the CONFIG section)
   - The crosswalk file (set `ICPSR_CROSSWALK_PATH` in the CONFIG section)
   - The institution metadata file (set `ICPSR_INST_META_PATH` in the CONFIG section)
4. Update the three path constants in the `CONFIG` section of `dmv_retention.R` to point to
   your downloaded files.

The `data/` directory is excluded from git.

## Dependencies

Install required R packages (R 4.1+ required):

```r
install.packages(c("haven", "dplyr"))
```

## Running the Script

```bash
Rscript dmv_retention.R
```

Outputs are written to `output/`:
- `output/state_retention.csv` — state-level retention rates by institution type
- `output/dmv_retention_by_institution.csv` — institution-level DMV retention rates

A summary table is also printed to the console.

## Reference

Conzelmann, J. G., Hemelt, S. W., Hershbein, B. J., Martin, S., Simon, A. E., & Stange, K. M.
(2023). Grads on the go: Measuring college-specific labor markets for graduates.
*Journal of Labor Economics.*
```

**Step 5: Create `output/.gitkeep`**

Create an empty file at `output/.gitkeep` to track the output directory in git.

**Step 6: Verify files exist**

```bash
ls -la output/
ls -la CLAUDE.md .gitignore .Renviron.example README.md
```

Expected: All files present, `output/` directory exists with `.gitkeep`.

**Step 7: Commit**

```bash
git add CLAUDE.md .gitignore .Renviron.example README.md output/.gitkeep
git commit -m "chore: add project documentation and supporting files"
```
<!-- END_TASK_1 -->

<!-- START_TASK_2 -->
### Task 2: Create dmv_retention.R skeleton

**Files:**
- Create: `dmv_retention.R`

**Step 1: Create the skeleton script**

```r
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

# Implemented in Phase 2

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
```

**Step 2: Verify the script parses without errors**

```bash
Rscript -e 'parse(file="dmv_retention.R")'
```

Expected: No output (clean exit). Any output indicates a syntax error — fix before proceeding.

**Step 3: Commit**

```bash
git add dmv_retention.R
git commit -m "chore: add dmv_retention.R skeleton with CONFIG, libraries, and section stubs"
```
<!-- END_TASK_2 -->
