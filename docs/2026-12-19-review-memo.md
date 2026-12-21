# DMV graduate retention: review findings

December 19, 2026

## Bottom line

The replication holds. `dmv_retention.R` matches all 101 state retention rates printed in Appendix Figure A4 of the paper. The DMV extension holds too: 62.7% of US-based LinkedIn alumni from the 117 DMV colleges live in DC, Maryland, or Virginia (60.1% under the population-adjusted count). Single-state numbers for DC, Maryland, and Virginia need care, because the paper's metro assignment rule distorts all three jurisdictions.

## What the review found

An independent reviewer recomputed every figure in the README straight from the raw ICPSR files without running the script. All 20 numbers in the results table and the college-type breakdown matched. I re-checked the reviewer's main findings before editing the repository.

The review caught three errors in my earlier writeup:

- I had claimed Figure A4 could not be used for validation because it is a shaded map. It actually prints whole-number percentages on every state; my text extraction had dropped the labels. I transcribed both panels from the rendered page, and all 101 values match the script's output once truncated (showing the paper truncates instead of rounding). `dmv_retention.R` now checks all 101 values on every run.
- My description of the paper's state assignment rule was incomplete. Each LinkedIn area goes to the state in its name, except that a college's own or nearest area counts toward the college's home state. Under that rule, a University of Virginia graduate living in Arlington counts as a DC resident. Virginia colleges have 80,590 alumni (13.5%) coded to DC this way, and Maryland colleges have 40,007 (9.8%). The unadjusted rates understate in-state retention for Maryland and Virginia and overstate it for DC. The combined DMV rate avoids the distortion because every Washington-area graduate lands in one of the three jurisdictions either way.
- Checking per-college rates against `InstitutionFile.dta` only confirms internal consistency, because those percentages come from the same state file the script reads. Matching them confirms the formula; Figure A4 is the external check.

The review also noted that the paper was published in the *Journal of Policy Analysis and Management* in 2025, so I updated the README citation to the journal version.

## What changed on December 19

- Added the Appendix Figure A4 check alongside the `InstitutionFile.dta` check in `dmv_retention.R`, warning on any mismatch.
- Appended population-adjusted columns to both output CSVs without altering the original columns.
- Fixed a broken data link and a DOI in the script that pointed to an unrelated paper.
- Fixed the data-dependent tests that had been silently skipping due to a wrong folder path, along with a bug in one test that surfaced once they ran. (The test suite was removed on December 21; the two validations in `dmv_retention.R` now stop the script on any mismatch.)

## Open questions

The Figure A4 values were transcribed by hand. The reviewer and I read them independently and got the same numbers, though nobody has checked them against the printed figure a third time.

The adjusted counts show how sensitive single-state numbers are to where Washington-area alumni are placed. The paper tested population-based placement and kept its own rule because the alternatives did not validate better. Choosing which version to report for DC, Maryland, and Virginia individually is a judgment call; for the combined DMV rate, the choice shifts the result by 2.6 points.
