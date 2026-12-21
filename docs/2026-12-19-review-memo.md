# DMV graduate retention: review findings

December 19, 2026

## Bottom line

The replication holds. The script's state retention rates match every value the paper prints in Appendix Figure A4, all 101 of them. The extension also holds: 62.7% of US-based LinkedIn alumni from the 117 DMV colleges live in DC, Maryland, or Virginia, or 60.1% under the population-adjusted count. The single-state numbers for the three jurisdictions need care, because the paper's method assigns alumni in the Washington area to states in a way that distorts DC, Maryland, and Virginia.

## What the review found

An independent reviewer recomputed every figure in the README from the raw ICPSR files without using the script. All 20 numbers in the results table and the by-type sentence reproduced. I re-checked the reviewer's main claims myself before changing anything.

The review caught three errors in what I had written.

First, I had said Figure A4 could not be used for validation because it is a shaded map. In fact it prints a whole-number percentage on every state, and my text extraction had dropped those labels. I transcribed both panels from the rendered page. All 101 values match the script's output once the script's rates are truncated, which shows the paper truncates instead of rounding. The script now runs this comparison every time.

Second, I had described the paper's state assignment rule incompletely. The rule assigns each LinkedIn area to the state in its name, except that a college's own or nearest area counts toward the college's home state. As a result, a University of Virginia graduate living in Arlington counts as a DC resident. Under this rule, 80,590 alumni of Virginia colleges (13.5%) and 40,007 alumni of Maryland colleges (9.8%) are counted as living in DC. The unadjusted in-state rates for Maryland and Virginia therefore understate how many graduates stay in those states, and DC's rate overstates it. The combined DMV rate is unaffected, because every Washington-area graduate counts toward one of the three jurisdictions either way.

Third, my check against the paper's own per-college in-state percentage only confirms internal consistency. That percentage is computed from the same file the script reads, so matching it proves the formula is the same and says nothing more. Figure A4 is now the external check.

The review also found that the paper was published in the *Journal of Policy Analysis and Management* in 2025. The README now cites the journal version.

## What changed in the repository

- The script checks its state rates against Figure A4 and its per-college rates against the dataset's own percentages, and warns on any mismatch.
- Both output files gained population-adjusted columns at the end. The original columns are unchanged.
- The tests that need the data had been skipped on every run because they looked in the wrong folder. Once they ran, one test turned out to have a bug that would have made it fail all along. Both problems are fixed, and all tests pass.
- I fixed a wrong data link and a DOI in the script that pointed to an unrelated paper.

## Open questions

The Figure A4 values were transcribed by hand. Both the reviewer and I read them independently and got the same results, but nobody has checked the transcription against the printed figure a third time.

The adjusted rates show how much the answer depends on where Washington-area alumni are placed. The paper tested population-based placement and kept its own rule because the alternatives did not validate better. Which version to report for DC, Maryland, and Virginia individually is a judgment call. For the combined DMV figure, the choice moves the result by 2.6 points.
