# DMV graduate retention

This repository replicates state-level college graduate retention rates from Conzelmann et al. (2025), "Grads on the Go," which uses LinkedIn profiles to track where alumni live after college. It then treats DC, Maryland, and Virginia as one region (the DMV) to measure what share of DMV college graduates stay anywhere in those three jurisdictions.

`dmv_retention.R` runs the replication and DMV calculation and writes two CSVs to `output/`. Two memos live in `docs/`: [a review of the replication](docs/2026-12-19-review-memo.md) and [an analysis of Virginia graduate retention and migration](docs/2026-12-21-virginia-memo.md), backed by the scripts in `analysis/virginia/`.

## Results for the DMV

A rate is the share of a college's US-based LinkedIn alumni living in the target area. Group rates pool alumni counts across every college in the group before dividing, so larger schools carry more weight. The DMV sample covers 117 colleges: 49 four-year private nonprofit, 39 two-year, and 29 four-year public.

The ICPSR dataset counts alumni by state in two ways, and the outputs include both. Under the unadjusted count (the paper's method), LinkedIn assigns alumni to metro areas like "Washington D.C. Metro Area," and each area goes to the state in its name. The exception is a college's own or nearest metro area, which counts toward the college's home state. Under that rule, a University of Maryland graduate living in Arlington counts as staying in Maryland, while a University of Virginia graduate living in Arlington counts as living in DC. Under the adjusted count, alumni in multi-state metro areas are split across those states by 2010 population.

| Graduates of colleges in | In home state, unadjusted | In home state, adjusted | Anywhere in DMV, unadjusted | Anywhere in DMV, adjusted |
|---|---|---|---|---|
| DC | 46.7% | 4.4% | 49.0% | 46.6% |
| Maryland | 56.7% | 45.7% | 67.1% | 64.2% |
| Virginia | 47.9% | 44.8% | 62.8% | 60.3% |
| All DMV colleges | n/a | n/a | 62.7% | 60.1% |

By college type, the DMV-wide retention rate (unadjusted, then adjusted) is 81.8% and 77.7% for two-year colleges, 67.4% and 64.6% for four-year public colleges, and 45.4% and 43.8% for four-year private nonprofit colleges.

The unadjusted single-state rates for DC, Maryland, and Virginia measure different things. Every DC college sits inside the Washington metro area, so DC's unadjusted rate counts Washington suburbs in Maryland and Virginia as DC. Split those suburbs by population and DC's rate drops to 4.4%. Maryland and Virginia colleges outside the Washington area get the reverse distortion: their graduates in Northern Virginia or Montgomery County count as DC residents. Virginia colleges have 80,590 alumni coded to DC (13.5% of their total), and Maryland colleges have 40,007 (9.8%). The unadjusted method understates in-state retention for Maryland and Virginia and overstates it for DC.

Pooling DC, Maryland, and Virginia removes that distortion, since every Washington-area graduate lands inside the DMV under the unadjusted count. The adjusted DMV rate is 2.6 points lower because population apportionment sends small shares of cross-border metros outside the DMV: the Washington area includes Hagerstown-Martinsburg and Winchester (reaching into West Virginia), and the Norfolk area reaches into North Carolina. Those adjusted counts reflect population shares, not observed addresses.

## How retention is calculated

For each college, `dmv_retention.R` divides alumni in the target states by total US-based LinkedIn alumni. The denominator includes US alumni whose specific location LinkedIn could not resolve, so unlocated alumni count as not retained. The target is the college's home state for in-state retention and DC, Maryland, and Virginia combined for the DMV rate.

Colleges are grouped into three types from IPEDS level and control: four-year public, four-year private nonprofit, and two-year. State and type rates sum alumni across colleges before dividing.

## Agreement with the paper

`dmv_retention.R` runs two checks on every execution and stops without writing outputs on any mismatch.

Against Appendix Figure A4 of the working paper (which prints a whole-number in-state retention percentage for every state, separately for four-year public and four-year private nonprofit colleges), all 101 printed values match the script's unadjusted state rates. The figure truncates percentages (Maryland's 55.7% public rate prints as 55). Those 101 values were transcribed by hand from the rendered figure into `dmv_retention.R`.

Against `InstitutionFile.dta`, all 2,600 colleges match the dataset's own in-state shares under both unadjusted and adjusted counts. Because `InstitutionFile.dta` derives those percentages from the same state file this script reads, that check confirms formula consistency.

## Limitations

- The counts cover LinkedIn users who report attending a college at any point from 2010 to 2015, in any program, including non-graduates. Locations are as of 2021.
- The paper finds lower LinkedIn coverage for two-year colleges than four-year colleges, and lower coverage for private colleges than public ones.
- 19.4% of US alumni from DMV colleges have no resolved location and count as not retained. The paper reports that unlocated alumni live outside the college's home state, which handles in-state rates cleanly, though some of them may live elsewhere in the DMV. That makes the combined DMV rate a lower bound.
- The paper tested population-based apportionment and kept its own metro rule because alternatives did not perform better in its validation. The adjusted figures here are a sensitivity check, not the paper's published numbers.

## Getting the data

The replication data is free to download from openICPSR but cannot be redistributed, so it is excluded from git.

1. Download "Grads on the Go" version V4 from openICPSR (project 170381, DOI [10.3886/E170381V4](https://doi.org/10.3886/E170381V4); requires a free account).
2. Unzip `GradsontheGo_Data_and_Codebooks_20220516.zip` into a folder named `Project Data` at the repository root.
3. Confirm these files exist:
   - `Project Data/Data/CollegeMarketShares_state.dta`
   - `Project Data/Data/InstitutionFile.dta`
   - `Project Data/Data/CollegeMarketShares_substate.dta` (only needed for `analysis/virginia/va_bounds.R`)

To store the files elsewhere, update `ICPSR_INST_GEO_PATH` and `ICPSR_INST_META_PATH` at the top of `dmv_retention.R`.

## Running the analysis

Requires R 4.1 or later and two packages:

```r
install.packages(c("haven", "dplyr"))
```

From the repository root:

```bash
Rscript dmv_retention.R
```

The script validates its results, prints a summary to the console, and writes both output CSVs. To compute a different multi-state region, edit `DMV_STATES` at the top of `dmv_retention.R`. Scripts in `analysis/virginia/` also run from the repository root with `Rscript`.

## Output files

`output/state_retention.csv` has one row per state and college type:

| Column | Description |
|---|---|
| `state` | Two-letter state code, including DC |
| `inst_type` | `4yr_public`, `4yr_private_nonprofit`, or `2yr` |
| `n_institutions` | Number of colleges in the group |
| `retention_rate` | Share of alumni living in the home state (0 to 1, unadjusted) |
| `n_alumni_total` | US-based LinkedIn alumni across the group |
| `n_alumni_in_state` | Alumni living in the home state, unadjusted count |
| `retention_rate_adj` | Same as `retention_rate`, using population-adjusted counts |
| `n_alumni_in_state_adj` | Alumni in the home state, population-adjusted count (can be fractional) |

`output/dmv_retention_by_institution.csv` has one row per college in DC, Maryland, or Virginia:

| Column | Description |
|---|---|
| `unitid` | IPEDS institution ID |
| `inst_name` | College name |
| `state` | DC, MD, or VA |
| `inst_type` | `4yr_public`, `4yr_private_nonprofit`, or `2yr` |
| `dmv_retention_rate` | Share of alumni living anywhere in the DMV (0 to 1, unadjusted) |
| `n_alumni_total` | US-based LinkedIn alumni |
| `n_alumni_in_dmv` | Alumni living in DC, Maryland, or Virginia, unadjusted count |
| `dmv_retention_rate_adj` | Same as `dmv_retention_rate`, using population-adjusted counts |
| `n_alumni_in_dmv_adj` | Alumni in the DMV, population-adjusted count (can be fractional) |

## Citation

Conzelmann, Johnathan G., Steven W. Hemelt, Brad J. Hershbein, Shawn Martin, Andrew Simon, and Kevin M. Stange. 2025. "Grads on the Go: Measuring College-Specific Labor Markets for Graduates." *Journal of Policy Analysis and Management* 44 (3): 741–763. https://doi.org/10.1002/pam.22553

Appendix Figure A4 is from the working paper version: Upjohn Institute Working Paper 23-393 (2023), https://doi.org/10.17848/wp23-393.

Data: Conzelmann et al., "Grads on the Go" replication data, openICPSR project 170381, version V4. https://doi.org/10.3886/E170381V4
