# DMV Graduate Retention Design

## Summary

This project replicates and extends a published academic analysis of college graduate retention — specifically, the in-state retention rates from Conzelmann et al. (2023), which measured what share of alumni from a given institution remained in the same state after graduation. The source data is a publicly available ICPSR dataset that pairs each institution with the top-15 LinkedIn geographies where its alumni are located, along with alumni counts. The primary goal of replication is to validate methodology: if the computed state-level rates match the paper's Appendix Figure A4 within a small tolerance, the approach is confirmed correct and the DMV-specific extension can be trusted.

The extension replaces the paper's state-by-state framing with a single combined DC+MD+VA region. For every institution located in the DMV, the script asks what share of that institution's alumni live anywhere in the DC/MD/VA metro area — treating the three jurisdictions as one destination. This is computed at the institution level, the institution-type level (4-year public, 4-year private non-profit, 2-year), and as a single combined DMV rate. The entire analysis lives in one R script with no database dependencies; data is read from locally downloaded `.dta` files and results are written to two CSVs.

## Definition of Done

1. Reproduce the paper's **state-level in-state retention rates** (Appendix Figure A4 from Conzelmann et al. 2023 "Grads on the Go") using the publicly available ICPSR dataset, validating that computed numbers match published figures closely enough to confirm correct methodology.
2. Produce a **combined DMV retention rate**: for institutions located in DC, MD, or VA — compute the share of their alumni residing anywhere in DC + MD + VA treated as a single destination region.
3. Output clean results (CSV and/or summary table) from an R script, following conventions consistent with the Investability project.

## Acceptance Criteria

### dmv-retention.AC1: State-level retention rates replicate the paper

- **dmv-retention.AC1.1 Success:** Computed in-state retention rates for all 50 states + DC match the paper's Appendix Figure A4 published values within ±2 percentage points for ≥80% of the spot-check set
- **dmv-retention.AC1.2 Success:** Rates are computed separately for 4-year public, 4-year private non-profit, and 2-year institutions (matching Figure A4's institution-type breakdown)
- **dmv-retention.AC1.3 Success:** All 50 states + DC appear in the output (states with very few institutions may have high uncertainty but are still reported)
- **dmv-retention.AC1.4 Edge:** Institutions whose home-state geography is absent from their top-15 geos are excluded from the retention numerator and logged with a warning — they are not counted as zero
- **dmv-retention.AC1.5 Failure:** Script stops with an informative error message if any required ICPSR data file is not found at the configured path

### dmv-retention.AC2: Combined DMV retention rate is computed correctly

- **dmv-retention.AC2.1 Success:** A single combined DMV retention rate is produced = alumni from DC/MD/VA institutions residing in any DMV geography ÷ all alumni from DC/MD/VA institutions
- **dmv-retention.AC2.2 Success:** DMV combined rate is computed by institution type (4-year public, 4-year private non-profit, 2-year)
- **dmv-retention.AC2.3 Success:** Institution-level breakdown is produced showing each DC/MD/VA institution's individual retention rate into the DMV region
- **dmv-retention.AC2.4 Edge:** Any LinkedIn geography whose CBSA maps to DC, MD, or VA is counted as DMV-retained — including multi-state metro geographies like "Greater Washington DC Area"
- **dmv-retention.AC2.5 Failure:** Script produces an informative warning if no institutions from a given DMV state (DC, MD, or VA) are found in the data

### dmv-retention.AC3: Clean R output

- **dmv-retention.AC3.1 Success:** `output/state_retention.csv` is written with columns: `state`, `inst_type`, `n_institutions`, `retention_rate`, `n_alumni_total`, `n_alumni_in_state`
- **dmv-retention.AC3.2 Success:** `output/dmv_retention_by_institution.csv` is written with columns: `unitid`, `inst_name`, `state`, `inst_type`, `dmv_retention_rate`, `n_alumni_total`, `n_alumni_in_dmv`
- **dmv-retention.AC3.3 Success:** A summary table is printed to the console showing: DMV combined rate overall, DMV combined rate by institution type, and individual DC/MD/VA retention rates for comparison
- **dmv-retention.AC3.4 Failure:** Script creates the `output/` directory if it doesn't exist — no failure due to missing output directory

## Glossary

- **ICPSR**: Inter-university Consortium for Political and Social Research — a data archive at the University of Michigan that distributes social-science datasets, including the alumni geography dataset used here.
- **Conzelmann et al. (2023) / "Grads on the Go"**: The academic paper this project replicates. It published state-level in-state graduate retention rates; Appendix Figure A4 is the specific output being validated against.
- **In-state retention rate**: The share of a given institution's LinkedIn-observed alumni who are located in the same state as the institution.
- **DMV**: DC, Maryland, and Virginia — treated here as a single combined destination region rather than three separate states.
- **DMV retention rate**: The share of alumni from DMV institutions who live in any DMV geography, computed by pooling all three states as one destination.
- **LinkedIn geography / `li_geo_id`**: LinkedIn's internal geographic unit, used to associate alumni with a location. One LinkedIn geography may span parts of multiple states (e.g., "Greater Washington DC Area").
- **Top-15 geos**: The ICPSR dataset only includes the 15 most common alumni locations per institution, not the full alumni distribution. Institutions with strong local concentration will have near-complete capture; those whose home metro falls outside the top 15 are excluded from the retention numerator.
- **CBSA (Core-Based Statistical Area)**: A U.S. Census Bureau geographic unit grouping a city and its surrounding communities. Used here as an intermediate mapping layer to resolve LinkedIn geographies to U.S. states.
- **Crosswalk**: A lookup table that maps one identifier to another — here, LinkedIn geography IDs to CBSAs and then to states.
- **`unitid`**: The IPEDS (federal education data system) unique identifier for a U.S. postsecondary institution. Used as the primary institution key throughout.
- **IPEDS**: Integrated Postsecondary Education Data System — the federal data collection system for U.S. colleges and universities. `unitid` originates here.
- **`.dta` file**: A Stata-format data file. The ICPSR dataset is distributed in this format and read into R using the `haven` package.
- **`haven`**: An R package for reading data files from other statistical software, including Stata's `.dta` format.
- **CONFIG block**: A named section at the top of the R script containing all user-configurable constants (file paths, state lists). Centralizes settings so the script can be adapted without editing logic code.
- **`noRowNamesCSV()`**: A helper function (borrowed from the Investability project) that writes a CSV without R's default row-number column, producing cleaner output files.
- **Institution type**: The Carnegie-style classification used throughout: 4-year public, 4-year private non-profit, or 2-year. Retention rates are computed separately for each type to match the paper's breakdowns.
- **Retention numerator / denominator**: The numerator is alumni from institution i who are located in the target geography G; the denominator is all alumni from institution i across all observed geographies. Institutions excluded from the numerator still contribute to the denominator.

## Architecture

Single R script (`dmv_retention.R`) with a CONFIG section at the top and five sequential sections. No database connections; data lives in locally-downloaded files from ICPSR.

**Data flow:**

```
ICPSR download (manual, one-time)
  → local .dta files on disk
  → R: load + validate
  → join institution metadata
  → map LinkedIn geos → states via CBSA crosswalk
  → compute state retention rates
  → compute DMV combined rate
  → write CSV outputs
```

**Key data structures:**

- `inst_geo` — main file: one row per institution × LinkedIn geography pair, with alumni count and share. Fields include institution identifier (`unitid`), LinkedIn geography ID (`li_geo_id`), and count of alumni (`n_alumni`).
- `crosswalk` — LinkedIn geography → CBSA → state mapping. Each LinkedIn geo maps to one or more CBSAs; this file resolves each to a primary U.S. state for state-level aggregation.
- `inst_meta` — institution metadata: `unitid`, institution name, state of location, institution type (4-year public, 4-year private non-profit, 2-year).

**Retention formula:**

For any geography group G (a state, or DC+MD+VA combined):

```
retention_G = sum(n_alumni for institution i in G WHERE li_geo maps to G)
            / sum(n_alumni for institution i in G, all geos)
```

Institutions whose home-state geography does not appear in their top-15 geos are excluded from the numerator; they contribute to the denominator. A warning is logged for each such institution.

## Existing Patterns

This is a new project. No existing R codebase to follow. The design borrows conventions from the Investability project (`<path-to-investability-repo>/Investability_v2.R`):

- CONFIG block at top of script with named constants
- `on.exit()` or explicit close for any connections (not needed here — file-only data)
- Helper functions defined before use
- `noRowNamesCSV()` pattern for writing output without row numbers
- `.Renviron.example` for documenting any credentials (none needed for this analysis)
- `CLAUDE.md` at project root documenting contracts and gotchas

Divergence: No database connections, no AWS/S3. Pure local file analysis.

## Implementation Phases

<!-- START_PHASE_1 -->
### Phase 1: Project Setup
**Goal:** Initialize project structure with skeleton R script and project documentation.

**Components:**
- `dmv_retention.R` — skeleton script with CONFIG section, section headers, and `library()` calls only; no analysis code yet
- `CLAUDE.md` — project documentation (purpose, data sources, script structure, output contracts)
- `.gitignore` — exclude `data/` directory (downloaded ICPSR files), `.Renviron`
- `.Renviron.example` — template (empty for this project; no credentials needed)
- `README.md` — instructions for downloading ICPSR data and running the script
- `output/` — empty directory (tracked via `.gitkeep`)

**Dependencies:** None (first phase)

**Done when:** Project files exist, `Rscript -e 'parse(file="dmv_retention.R")'` passes with no errors.
<!-- END_PHASE_1 -->

<!-- START_PHASE_2 -->
### Phase 2: Data Acquisition & Validation
**Goal:** Load ICPSR data files and validate their structure matches expectations.

**Components:**
- Section 2 in `dmv_retention.R` — loads `inst_geo`, `crosswalk`, and `inst_meta` from configurable file paths using `haven::read_dta()`
- Data validation assertions: expected column names present, row counts in plausible range (~2,600 institutions × up to 15 geos for `inst_geo`; ~278 rows for `crosswalk`)
- Informative `stop()` messages for missing files or unexpected column names
- CONFIG variables: `ICPSR_INST_GEO_PATH`, `ICPSR_CROSSWALK_PATH`, `ICPSR_INST_META_PATH`

**Dependencies:** Phase 1 (project setup, script skeleton, `data/` directory in .gitignore)

**Done when:** Script loads all three data frames from disk, prints row counts and column names for each, and stops with an informative error if any file is missing or malformed.
<!-- END_PHASE_2 -->

<!-- START_PHASE_3 -->
### Phase 3: State Retention Computation
**Goal:** Compute state-level in-state retention rates by institution type and validate against paper's published values.

**Components:**
- Section 3 in `dmv_retention.R` — joins `inst_meta` to `inst_geo` on `unitid`; joins `crosswalk` to resolve each LinkedIn geography to a U.S. state; computes retention rates using the formula `sum(n_alumni where li_state == inst_state) / sum(n_alumni all geos)`, grouped by institution state and institution type
- Warning log for institutions whose home-state geography is absent from their top-15 geos
- Validation table comparing computed rates to paper's Appendix Figure A4 published values for a spot-check subset of states and institution types (tolerance: ±2 percentage points)
- `validate_state_retention()` helper in `dmv_retention.R` — takes computed rates and hardcoded paper values, returns pass/fail table

**Dependencies:** Phase 2 (data loaded and validated)

**Verifies:** dmv-retention.AC1.1, dmv-retention.AC1.2, dmv-retention.AC1.3, dmv-retention.AC1.4, dmv-retention.AC1.5

**Done when:** State retention rates computed for all states, validation spot-check prints PASS for ≥80% of states in the check set, warning log produced for excluded institutions.
<!-- END_PHASE_3 -->

<!-- START_PHASE_4 -->
### Phase 4: DMV Combined Metric
**Goal:** Compute the combined DC+MD+VA retention rate treating all three as one destination region.

**Components:**
- Section 4 in `dmv_retention.R` — filters `inst_geo` to institutions in DC, MD, or VA; maps LinkedIn geographies to a boolean `is_dmv` flag (true if the geo's CBSA is primarily in DC, MD, or VA); computes `sum(n_alumni where is_dmv == TRUE) / sum(n_alumni all geos)` across all DMV institutions combined and by institution type; computes institution-level breakdown
- `DMV_STATES <- c("DC", "MD", "VA")` CONFIG constant
- Note in script explaining the DC metro LinkedIn geography spans all three states and is counted as DMV-retained

**Dependencies:** Phase 3 (state retention computation, crosswalk join already performed)

**Verifies:** dmv-retention.AC2.1, dmv-retention.AC2.2, dmv-retention.AC2.3, dmv-retention.AC2.4, dmv-retention.AC2.5

**Done when:** Single combined DMV retention rate computed; institution-type breakdown computed; institution-level table showing each DMV school's individual retention rate into the DMV region.
<!-- END_PHASE_4 -->

<!-- START_PHASE_5 -->
### Phase 5: Output
**Goal:** Write clean CSVs and print summary table.

**Components:**
- Section 5 in `dmv_retention.R` — writes `output/state_retention.csv` and `output/dmv_retention_by_institution.csv` using a `noRowNamesCSV()` helper; prints formatted summary table to console showing DMV combined rate, DMV rate by institution type, and individual DC/MD/VA rates for comparison
- Output column contracts (see Additional Considerations)
- `output/` directory creation if missing

**Dependencies:** Phase 4 (all retention computations complete)

**Verifies:** dmv-retention.AC3.1, dmv-retention.AC3.2, dmv-retention.AC3.3, dmv-retention.AC3.4

**Done when:** Both CSV files written with correct columns, summary table printed, script exits cleanly.
<!-- END_PHASE_5 -->

## Additional Considerations

**Output column contracts:**

`output/state_retention.csv`:

| Column | Type | Description |
|--------|------|-------------|
| `state` | character | 2-letter state abbreviation or "DC" |
| `inst_type` | character | "4yr_public", "4yr_private_nonprofit", "2yr" |
| `n_institutions` | integer | Number of institutions contributing to rate |
| `retention_rate` | numeric | In-state retention rate (0–1) |
| `n_alumni_total` | integer | Total LinkedIn alumni across all geos |
| `n_alumni_in_state` | integer | Alumni in home-state geos |

`output/dmv_retention_by_institution.csv`:

| Column | Type | Description |
|--------|------|-------------|
| `unitid` | integer | IPEDS institution identifier |
| `inst_name` | character | Institution name |
| `state` | character | DC, MD, or VA |
| `inst_type` | character | "4yr_public", "4yr_private_nonprofit", "2yr" |
| `dmv_retention_rate` | numeric | Share of alumni in any DMV geo (0–1) |
| `n_alumni_total` | integer | Total LinkedIn alumni |
| `n_alumni_in_dmv` | integer | Alumni in DMV geos |

**ICPSR data constraint:** Only the top-15 LinkedIn geographies per institution are included. Institutions with strong local concentration (common for DMV schools given the dense metro area) will have near-complete data. Institutions whose home metro falls outside the top 15 are excluded from the retention numerator; the warning log identifies them by name.

**Validation tolerance:** ±2 percentage points against Appendix Figure A4 is reasonable given minor methodological differences (e.g., vintage year, institution inclusion criteria). If more than 20% of states fail the spot-check, the script should surface a warning prompting manual review before trusting the DMV metric.
