# DMV graduate retention

This project uses the public data from "Grads on the Go" by Conzelmann and coauthors, a paper that tracks where college graduates live after they finish school using LinkedIn profiles. The paper reports what share of each college's graduates stay in the college's home state. This project reproduces those in-state retention rates for every state. It then treats DC, Maryland, and Virginia as one region (the DMV) and measures how many graduates of DMV colleges stay anywhere in that region.

A single R script, `dmv_retention.R`, does the whole analysis and writes two CSV files to `output/`.

## Results for the DMV

A rate is the share of a college's US-based LinkedIn alumni who live in the target area. A group rate pools alumni across every college in the group, so large schools count for more. The analysis covers 117 DMV colleges: 49 four-year private nonprofit, 39 two-year, and 29 four-year public.

The dataset counts alumni by state in two ways, and the outputs report both:

- **Unadjusted**, the paper's method. Alumni are located in LinkedIn areas such as "Washington D.C. Metro Area", and each area is assigned to the state in its name. The exception is the area that contains or is nearest to the college: alumni there count toward the college's home state. A University of Maryland graduate living in Arlington counts as staying in Maryland, while a University of Virginia graduate living in Arlington counts as living in DC.
- **Adjusted.** Alumni in an area that spans several states are split across those states by 2010 population.

| Graduates of colleges in | In home state, unadjusted | In home state, adjusted | Anywhere in DMV, unadjusted | Anywhere in DMV, adjusted |
|---|---|---|---|---|
| DC | 46.7% | 4.4% | 49.0% | 46.6% |
| Maryland | 56.7% | 45.7% | 67.1% | 64.2% |
| Virginia | 47.9% | 44.8% | 62.8% | 60.3% |
| All DMV colleges | n/a | n/a | 62.7% | 60.1% |

By college type, the DMV-wide rate (unadjusted, then adjusted) is 81.8% and 77.7% for two-year colleges, 67.4% and 64.6% for four-year public colleges, and 45.4% and 43.8% for four-year private nonprofit colleges.

The unadjusted in-state rates for the three jurisdictions measure different things. DC colleges are all inside the Washington area, so their unadjusted rate counts every graduate in the Washington suburbs as staying in DC. Under the adjusted count, most of those graduates are assigned to Maryland and Virginia, and DC's rate falls to 4.4%. Colleges in Maryland and Virginia outside the Washington area have the opposite problem: their graduates in Northern Virginia or Montgomery County count as living in DC. Virginia colleges have 80,590 alumni counted as DC residents this way, 13.5% of their total, and Maryland colleges have 40,007, or 9.8%. So the unadjusted Maryland and Virginia rates understate how many graduates stay in the state, and DC's overstates it.

The DMV-wide rate avoids this problem, because every Washington-area graduate lands somewhere in DC, Maryland, or Virginia under the unadjusted count. The adjusted DMV rate is 2.6 points lower. The adjustment splits some LinkedIn areas into states outside the DMV: the Washington area includes Hagerstown-Martinsburg and Winchester, which reach into West Virginia, and the Norfolk area reaches into North Carolina. The adjusted figures assign alumni by population share, not by where anyone actually lives.

## How retention is calculated

For each college, the script divides the number of alumni found in the target states by the college's total count of US-based LinkedIn alumni. The total includes alumni known to live in the US whose location LinkedIn could not resolve, so those alumni count as not retained. For the in-state rate the target is the college's own state. For the DMV rate the target is DC, Maryland, and Virginia together.

Colleges fall into three types, taken from IPEDS level and control: four-year public, four-year private nonprofit, and two-year. State and type rates add up alumni counts across colleges before dividing, so they are weighted by alumni.

## Agreement with the paper

Each time `dmv_retention.R` runs, it checks its results against the paper in two ways and warns on any mismatch.

The first check compares state rates with Appendix Figure A4 of the paper. The figure prints an in-state retention percentage for every state, separately for four-year public and four-year private nonprofit colleges. All 101 printed values match this project's unadjusted state rates. The figure truncates its values instead of rounding them, so Maryland's public rate of 55.7% prints as 55. The values were transcribed by hand from the figure into the script.

The second check compares each college's in-state share with the percentage stored in the dataset's institution file. All 2,600 colleges match under both counts. That percentage was computed from the same state file this project uses, so the match confirms the formula rather than an independent result.

## Limitations

- The counts cover LinkedIn users who report attending a college at some point from 2010 to 2015, in any program, so they include people who did not graduate. Locations are as of 2021.
- The paper finds LinkedIn coverage is lower for two-year colleges than for four-year colleges, and lower for private colleges than for public ones.
- About one in five US alumni of DMV colleges, 19.4%, have no resolved location, and the formula counts them as not retained. The paper reports that these alumni live outside the college's home state, so the in-state rates handle them correctly. They could still live elsewhere in the DMV, so the DMV rate is a lower bound.
- The paper tested population-based apportionment and kept its own metro rule, because the alternatives did not perform better in its validation. The adjusted figures here are a sensitivity check and are not the paper's numbers.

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
| `n_alumni_in_state` | Those alumni living in the home state, unadjusted count |
| `retention_rate_adj` | Same as `retention_rate`, using the population-adjusted count |
| `n_alumni_in_state_adj` | Alumni in the home state, population-adjusted count (can be fractional) |

`output/dmv_retention_by_institution.csv` has one row per college in DC, Maryland, or Virginia:

| Column | Description |
|---|---|
| `unitid` | IPEDS institution ID |
| `inst_name` | College name |
| `state` | DC, MD, or VA |
| `inst_type` | `4yr_public`, `4yr_private_nonprofit`, or `2yr` |
| `dmv_retention_rate` | Share of alumni living anywhere in the DMV, from 0 to 1, unadjusted count |
| `n_alumni_total` | US-based LinkedIn alumni |
| `n_alumni_in_dmv` | Those alumni living in DC, Maryland, or Virginia, unadjusted count |
| `dmv_retention_rate_adj` | Same as `dmv_retention_rate`, using the population-adjusted count |
| `n_alumni_in_dmv_adj` | Alumni in the DMV, population-adjusted count (can be fractional) |

## Tests

The `tests/` folder holds shell and R tests for the script's checks and outputs. The tests that need the downloaded data look for it in `Project Data/` and are skipped when it is missing. `tests/README.md` describes each test.

```bash
bash tests/run-all-tests.sh
```

## Citation

Conzelmann, Johnathan G., Steven W. Hemelt, Brad J. Hershbein, Shawn Martin, Andrew Simon, and Kevin M. Stange. 2025. "Grads on the Go: Measuring College-Specific Labor Markets for Graduates." *Journal of Policy Analysis and Management* 44 (3): 741–763. https://doi.org/10.1002/pam.22553

Appendix Figure A4 is cited from the working paper version: Upjohn Institute Working Paper 23-393 (2023), https://doi.org/10.17848/wp23-393.

Data: Conzelmann et al., "Grads on the Go" replication data, openICPSR project 170381, version V4. https://doi.org/10.3886/E170381V4
