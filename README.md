# DMV graduate retention

This project uses the public data from "Grads on the Go" (Conzelmann et al., 2023), a paper that tracks where college graduates live after they finish school using LinkedIn profiles. The paper reports what share of each college's graduates stay in the college's home state. This project reproduces those in-state retention rates for every state. It then treats DC, Maryland, and Virginia as one region (the DMV) and measures how many graduates of DMV colleges stay anywhere in that region.

A single R script, `dmv_retention.R`, does the whole analysis and writes two CSV files to `output/`.

## Results for the DMV

A rate is the share of a college's US-based LinkedIn alumni who live in the target area. A group rate pools alumni across every college in the group, so large schools count for more. The analysis covers 117 DMV colleges: 49 four-year private nonprofit, 39 two-year, and 29 four-year public.

The script's output files use the dataset's unadjusted state counts. Those counts put each LinkedIn metro area in a single state, so the whole Washington metro area counts as DC, and none of it as Maryland or Virginia. That makes the unadjusted in-state rates for DC colleges far too high. The dataset also has population-adjusted counts, which split a multi-state metro area across its states by population. The table shows both. The adjusted figures were computed separately from the same data file and are not in `output/`.

| Graduates of colleges in | In home state, unadjusted | In home state, adjusted | Anywhere in DMV, unadjusted | Anywhere in DMV, adjusted |
|---|---|---|---|---|
| DC | 46.7% | 4.4% | 49.0% | 46.6% |
| Maryland | 56.7% | 45.7% | 67.1% | 64.2% |
| Virginia | 48.0% | 44.8% | 62.8% | 60.3% |
| All DMV colleges | n/a | n/a | 62.7% | 60.1% |

By college type, the DMV-wide rate (unadjusted, then adjusted) is 81.8% and 77.7% for two-year colleges, 67.4% and 64.6% for four-year public colleges, and 45.4% and 43.8% for four-year private nonprofit colleges.

The DMV-wide rate holds up under either count, because both versions place nearly all Washington-area alumni somewhere in DC, Maryland, or Virginia. The adjusted rate is a few points lower, partly because adjustment moves some metro-area alumni into neighboring states outside the DMV, such as West Virginia. The single-state rates depend heavily on which count you use, so read the adjusted ones.

## How retention is calculated

For each college, the script divides the number of alumni found in the target states by the college's total count of US-based LinkedIn alumni. The total includes alumni known to live in the US whose location LinkedIn could not resolve, so those alumni count as not retained. For the in-state rate the target is the college's own state. For the DMV rate the target is DC, Maryland, and Virginia together.

Colleges fall into three types, taken from IPEDS level and control: four-year public, four-year private nonprofit, and two-year. State and type rates add up alumni counts across colleges before dividing, so they are weighted by alumni.

## Agreement with the paper

The paper's institution file includes its own in-state share for each college (`pginstate`). Computed with this project's formula from the unadjusted counts, the in-state share matches `pginstate` exactly for all 2,600 colleges in the data. Computed from the adjusted counts, it matches the paper's adjusted share (`pginstate_adj`) exactly. The calculation reproduces the paper's college-level figures under both counts.

The state-level rates have not been compared with the paper's published state figures. The script has a spot-check against Appendix Figure A4 of the paper, but its reference values are still blank, so that check is skipped. The paper may average college rates within a state, and this project pools alumni instead, so the two could differ even when the college-level numbers agree.

## Limitations

- The rates describe graduates who have LinkedIn profiles, not all graduates.
- `dmv_retention.R` uses the unadjusted state counts (`geo_count_state`). Switching it to the adjusted counts (`geo_count_state_adj`) would make its in-state output match the adjusted figures above.

## Getting the data

The data is free to download but cannot be redistributed, so it is not in this repository.

1. Download "Grads on the Go" version V4 from openICPSR (project 170381, DOI [10.3886/E170381V4](https://doi.org/10.3886/E170381V4)). Downloading requires a free account.
2. Unzip `GradsontheGo_Data_and_Codebooks_20220516.zip` into a folder named `Project Data` at the root of this repository.
3. Confirm these two files exist:
   - `Project Data/Data/CollegeMarketShares_state.dta`
   - `Project Data/Data/InstitutionFile.dta`

To keep the data somewhere else, change `ICPSR_INST_GEO_PATH` and `ICPSR_INST_META_PATH` at the top of `dmv_retention.R`. Git ignores the `Project Data` folder.

## Running the analysis

The script needs R 4.1 or later and two packages:

```r
install.packages(c("haven", "dplyr"))
```

From the repository root, run:

```bash
Rscript dmv_retention.R
```

The script prints a summary table to the console and writes the two output files. To measure a different region, edit `DMV_STATES` at the top of the script.

## Output files

`output/state_retention.csv` has one row per state and college type:

| Column | Description |
|---|---|
| `state` | Two-letter state code, including DC |
| `inst_type` | `4yr_public`, `4yr_private_nonprofit`, or `2yr` |
| `n_institutions` | Number of colleges in the group |
| `retention_rate` | Share of alumni living in the home state, from 0 to 1 |
| `n_alumni_total` | US-based LinkedIn alumni across the group |
| `n_alumni_in_state` | Those alumni living in the home state |

`output/dmv_retention_by_institution.csv` has one row per college in DC, Maryland, or Virginia:

| Column | Description |
|---|---|
| `unitid` | IPEDS institution ID |
| `inst_name` | College name |
| `state` | DC, MD, or VA |
| `inst_type` | `4yr_public`, `4yr_private_nonprofit`, or `2yr` |
| `dmv_retention_rate` | Share of alumni living anywhere in the DMV, from 0 to 1 |
| `n_alumni_total` | US-based LinkedIn alumni |
| `n_alumni_in_dmv` | Those alumni living in DC, Maryland, or Virginia |

## Tests

The `tests/` folder holds shell and R tests for the script's checks and outputs. Some of them need the downloaded data. `tests/README.md` explains which ones need it and how to run them.

```bash
bash tests/run-all-tests.sh
```

## Citation

Conzelmann, Johnathan G., Steven W. Hemelt, Brad J. Hershbein, Shawn Martin, Andrew Simon, and Kevin M. Stange. 2023. "Grads on the Go: Measuring College-Specific Labor Markets for Graduates." Upjohn Institute Working Paper 23-393. Kalamazoo, MI: W.E. Upjohn Institute for Employment Research. https://doi.org/10.17848/wp23-393
