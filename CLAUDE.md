# DMV Graduate Retention — CLAUDE.md

_Last verified: 2026-12-21_

## Purpose

Replicates state-level graduate retention rates from Conzelmann et al. (2025) "Grads on the Go" (openICPSR 170381 V4) and extends the analysis to the DC+MD+VA (DMV) region and Virginia-specific migration/retention checks.

## Layout

- `dmv_retention.R` — main replication and DMV calculation; writes both CSVs in `output/` and validates against `InstitutionFile.dta` (`pginstate`, `pginstate_adj`) and Appendix Figure A4 (101 values).
- `analysis/virginia/` — 6 standalone R scripts backing `docs/2026-12-21-virginia-memo.md` (`dmv_by_state.R`, `net_flows.R`, `net_sensitivity.R`, `pseo.R`, `regions.R`, `va_bounds.R`).
- `output/` — generated CSVs (`state_retention.csv`, `dmv_retention_by_institution.csv`).
- `docs/` — written memos (`2026-12-19-review-memo.md`, `2026-12-21-virginia-memo.md`).

## Dependencies & Data

- R 4.1+ with `haven` and `dplyr`.
- Download openICPSR project 170381 V4 into `Project Data/` (gitignored; never commit):
  - `Project Data/Data/CollegeMarketShares_state.dta`
  - `Project Data/Data/InstitutionFile.dta`
  - `Project Data/Data/CollegeMarketShares_substate.dta` (used only by `analysis/virginia/va_bounds.R`)

## Output Contracts

- `inst_type` is always one of `"4yr_public"`, `"4yr_private_nonprofit"`, `"2yr"`.
- `output/state_retention.csv`: `state, inst_type, n_institutions, retention_rate, n_alumni_total, n_alumni_in_state, retention_rate_adj, n_alumni_in_state_adj`
- `output/dmv_retention_by_institution.csv`: `unitid, inst_name, state, inst_type, dmv_retention_rate, n_alumni_total, n_alumni_in_dmv, dmv_retention_rate_adj, n_alumni_in_dmv_adj`
- Append new columns at the end and keep `README.md` in sync.

## Known Gotchas

- **Metro assignment rule (footnote 20):** Unadjusted counts assign each LinkedIn area to the state in its name, except that a college's own or nearest metro counts toward its home state even across state lines (Georgetown VA = 0; George Mason DC = 0). Alumni of non-Washington MD/VA colleges living in the Washington metro count as DC (UVA: 10,446 DC vs. 9,766 VA), so unadjusted MD/VA in-state rates understate in-state residence. `_adj` splits multi-state metros by 2010 population (DC in-state drops from 46.7% to 4.4%). Combined DMV rates are unaffected by the border split.
- **Denominator:** `alum_uscount` includes US alumni with unresolved location; excluding `UNLOCATED` from numerators treats them as not retained.
- **Pooled rates:** Group rates sum numerators and denominators before dividing, not averages of college rates.
- **Figure A4 truncation:** Appendix Figure A4 prints truncated integers (not rounded), and `pdftotext` drops the labels; `PUBLISHED_A4` in `dmv_retention.R` was transcribed from the rendered page.
- **CSV encoding:** ICPSR `.csv` copies are `latin-1`; scripts read `.dta`.
