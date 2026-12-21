# Does Virginia lose its college graduates?

December 21, 2026

## Summary

Virginia looks like a heavy exporter of college graduates in the "Grads on the Go" data mainly because of how the dataset handles the Washington metro area and online universities. Adjusted for both, Virginia keeps graduates in the region at a typical rate, and its net migration of graduates falls between a modest loss and a modest gain. This dataset cannot pin down the exact share of Virginia graduates living inside Virginia itself, because LinkedIn does not separate Arlington from Bethesda.

## Why the published figure overstates the loss

The paper's net migration map (Figure 5) puts Virginia at -42%: 42% fewer four-year college graduates live in Virginia than Virginia's colleges produced. Only five states score lower. That figure reproduces directly from the public data.

LinkedIn reports location only at the metro level, such as "Washington D.C. Metro Area." The paper assigns each metro area to the state in its name, except that a college's own or nearest metro counts toward the college's home state. Under that rule, a George Mason graduate living anywhere in the Washington area counts as living in Virginia, while a University of Virginia graduate living in Fairfax counts as living in DC. UVA has 10,446 alumni counted as DC residents and 9,766 counted as Virginia residents.

That rule fits the paper's main question: whether a college's graduates stay in its local labor market. It breaks down when counts are summed to state totals in the DMV, where one metro area spans three jurisdictions and Northern Virginia holds a large share of the metro population. The authors note this in footnote 20; they tested splitting cross-border metros by population and kept their rule because alternatives did not validate better at the college level.

The dataset includes population-adjusted counts that split each cross-border metro across its states by 2010 population. Under that split, the number of college graduates counted as living in Virginia jumps from 303,711 to 494,396.

## Net migration under a population split

The adjusted counts assign 43.9% of Washington-area residents to Virginia, matching Virginia's share of the metro population. Virginia's net flow depends on what share of Washington-area graduates actually live in Virginia, which LinkedIn cannot observe:

| Virginia's share of Washington-area graduates | Virginia net flow |
|---|---|
| 30% | -7.3% |
| 37.7% | 0 |
| 43.9% (population share) | +5.8% |
| 50% | +11.6% |

These figures include all colleges, count only alumni with a known location, and apply the same definition to every state. On that basis the median state's net flow is -13.5%, putting Virginia above the median across the entire table.

One alternative definition pulls Virginia down sharply. The paper states that alumni with no resolved location live outside their college's state, and Virginia has more of them than most states (21.8% vs. 16.0% nationally). Counting unlocated alumni as departures puts Virginia at -17.2% at the 43.9% population share. I did not compute the other states on that basis, so there is no national benchmark for it yet.

## Where Virginia's graduates live

Liberty University is Virginia's largest college by LinkedIn alumni (85,001), and only 24.7% of its alumni live in the DMV. Liberty runs one of the largest online programs in the country, which comes from general knowledge rather than this dataset. The data is consistent with it: 60% of Liberty's undergraduates are 25 or older, and 53% of its LinkedIn alumni have no resolved location. Many of its students likely never lived in Virginia. The figures below exclude Liberty.

Under the population-adjusted counts, alumni of Virginia colleges split as follows:

- 48.9% live in Virginia.
- 17.4% live in Maryland or DC.
- 17.2% live elsewhere in the US.
- 16.6% have no resolved location.

That 48.9% likely understates Virginia's true in-state share. Graduates of Virginia colleges who move to the Washington area probably lean toward Northern Virginia, while the population split assigns them in proportion to total metro population. George Mason shows the scale of that distortion: its share of alumni counted in Virginia drops from 76.1% under the paper's rule to 35.7% under the population split. Because 31.3% of Virginia-college alumni live in the Washington area, the true in-state share sits somewhere between 35.2% (none of them in Virginia) and 66.5% (all of them).

Treating DC, Maryland, and Virginia as one region sidesteps the border split. Without Liberty, 66.2% of Virginia-college alumni live in the DMV. That lands in the middle of the multi-state regions I compared it against, including Illinois-Indiana-Wisconsin (66.5%) and Ohio-Kentucky-Indiana (63.5%).

## Employment records

The ICPSR file also includes Census employment outcomes (PSEO) for 64 Virginia institutions. Among employed undergraduate completers, 66.7% work for a Virginia employer one year after finishing, 60.4% after five years, and 54.7% after ten. Liberty's one-year share is 31.5%.

Across the 17 states with PSEO data in the file, Virginia ranks 11th at one year (median: 71.1%). PSEO tracks employer state instead of home state, so a Northern Virginia resident commuting to a DC or Maryland job counts as out of state. That bias pushes Virginia down, though the PSEO file does not show how much of the gap comes from commuting. State coverage also varies, so the ranking is rough.

Virginia's higher-education agency (SCHEV) links graduates to state unemployment-insurance wage records. Those records omit federal employment and out-of-state employers, missing Northern Virginia residents who work for the federal government or DC employers. Getting a clean in-state residence rate for Virginia graduates requires data with home addresses, such as tax or driver's license records.

## Limitations

- The LinkedIn counts include anyone who reports attending a college from 2010 to 2015, in any program, including non-graduates. Locations are as of 2021.
- LinkedIn coverage is lower for two-year and private colleges.
- I chose the multi-state comparison regions by hand, and several states appear in more than one region. Online universities were excluded only from the DMV figures.

## Reproducing these figures

All scripts live in `analysis/virginia/` and run from the repository root once the ICPSR data is in `Project Data/` (see the README). Net migration and bounds come from `net_flows.R`, `net_sensitivity.R`, and `va_bounds.R`; destinations and the Liberty exclusion from `dmv_by_state.R`; regional benchmarks from `regions.R`; and employment figures from `pseo.R`. An independent reviewer recomputed the main figures from the raw data before this memo was written.
