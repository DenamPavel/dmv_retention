# Does Virginia lose its college graduates?

December 21, 2026

## Summary

Virginia looks like a heavy exporter of college graduates in the "Grads on the Go" data mainly because of how the data counts the Washington metro area and online universities. Corrected for those two problems, Virginia keeps graduates in the region at a typical rate, and its net migration of graduates is somewhere between a modest loss and a modest gain. The share of Virginia graduates who live inside Virginia itself cannot be measured precisely from this source, because LinkedIn does not distinguish Arlington from Bethesda.

## Why the published figure overstates the loss

The paper's net migration map (Figure 5) puts Virginia at -42%: 42% fewer four-year college graduates live in Virginia than Virginia's colleges produced. Only five states score lower. That figure reproduces exactly from the public data.

LinkedIn reports where people live only at the metro level, such as "Washington D.C. Metro Area." The paper assigns each metro area to the state in its name. The one exception is the area around the college itself, which counts toward the college's home state. Under this rule, a George Mason graduate living anywhere in the Washington area counts as living in Virginia. A University of Virginia graduate living in Fairfax counts as living in DC. UVA has 10,446 alumni counted as DC residents and 9,766 counted as Virginia residents.

The rule makes sense for the paper's main question, which is whether a college's graduates stay in its local labor market. It breaks down when the counts are added up to state totals in the DMV, where one metro area spans three jurisdictions and Northern Virginia holds a large share of its population. The paper's authors note the issue (footnote 20). They tested splitting cross-border metros by population and kept their rule, because the alternatives did not validate better at the college level.

The dataset also includes population-adjusted counts, which split each cross-border metro across its states by 2010 population. Under that split, the number of college graduates counted as living in Virginia rises from 303,711 to 494,396.

## Net migration under a population split

The adjusted counts assign 43.9% of Washington-area residents to Virginia, matching Virginia's share of the metro population. Virginia's net flow depends on that share, which LinkedIn cannot observe for graduates specifically:

| Virginia's share of Washington-area graduates | Virginia net flow |
|---|---|
| 30% | -7.3% |
| 37.7% | 0 |
| 43.9% (population share) | +5.8% |
| 50% | +11.6% |

These figures include all colleges, count only alumni with a known location, and use the same definition for every state. On that basis the median state's net flow is -13.5%, and Virginia beats the median across the whole range in the table.

One alternative definition lowers Virginia's figure considerably. The paper states that alumni with no resolved location live outside their college's state. Virginia has more of them than most states, 21.8% against 16.0% nationally. Counting them as departures puts Virginia at -17.2% at the population share. I did not compute the other states on this basis, so that number has no benchmark yet.

## Where Virginia's graduates live

Liberty University is the largest college in Virginia by LinkedIn alumni (85,001), and only 24.7% of its alumni live in the DMV. Liberty runs one of the country's largest online programs. Sixty percent of its undergraduates are 25 or older, and 53% of its LinkedIn alumni have no resolved location, so many of its "graduates" probably never lived in Virginia. The figures below exclude it.

Using the adjusted counts, Virginia-college alumni divide as follows:

- 48.9% live in Virginia.
- 17.4% live in Maryland or DC.
- 17.2% live elsewhere in the US.
- 16.6% have no resolved location.

The 48.9% is probably an undercount. Graduates of Virginia colleges who live in the Washington area likely lean toward the Virginia suburbs, but the population split assigns them the way it assigns everyone else. George Mason shows how large the effect can be: the share of its alumni counted in Virginia falls from 76.1% under the paper's rule to 35.7% under the population split. Since 31.3% of Virginia-college alumni live in the Washington area, the true in-state share could be anywhere from 35.2% (none of them in Virginia) to 66.5% (all of them).

Counting the whole DMV as one region avoids this problem. Without Liberty, 66.2% of Virginia-college alumni live in DC, Maryland, or Virginia. That rate falls in the middle of the multi-state regions I compared it with, such as Illinois-Indiana-Wisconsin (66.5%) and Ohio-Kentucky-Indiana (63.5%).

## Employment records

The dataset also contains Census employment outcomes (PSEO) for 64 Virginia institutions. Of employed undergraduate completers, 66.7% work for a Virginia employer one year after finishing, 60.4% after five years, and 54.7% after ten. Liberty's one-year figure is 31.5%.

Among the 17 states with PSEO data in the file, Virginia ranks 11th at one year; the median is 71.1%. This measure records where people work rather than where they live, so a Northern Virginia resident commuting to a job in DC or Maryland counts as out of state. That bias works against Virginia, and the data cannot say how much of the gap it explains. Coverage also varies by state, so the ranking is rough.

Virginia's higher-education agency (SCHEV) links graduates to state unemployment-insurance wage records. Those records leave out federal employment and out-of-state jobs, so they miss Northern Virginia residents who work for the federal government or for DC employers. A firm in-state residence figure for Virginia graduates needs a source that records home address, such as tax or driver's license records.

## Limitations

- The LinkedIn counts cover anyone who reports attending a college at some point from 2010 to 2015, in any program, including people who did not graduate. Locations are as of 2021.
- LinkedIn coverage is lower for two-year and private colleges.
- The regional comparison uses regions I chose, and some states appear in two of them. Online universities were removed only from the DMV figures.

## Reproducing these figures

The scripts are in `analysis/virginia/`. Run them from the repository root after downloading the data as described in the README. The net migration and bounds figures come from `net_flows.R`, `net_sensitivity.R`, and `va_bounds.R`. Destinations and the Liberty exclusion come from `dmv_by_state.R`, the regional comparison from `regions.R`, and the employment figures from `pseo.R`. An independent reviewer recomputed the main figures from the raw data before this memo was written.
