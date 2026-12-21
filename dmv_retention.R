# Replicates state-level graduate retention rates from Conzelmann et al. (2025)
# "Grads on the Go" (openICPSR project 170381 V4) and computes combined DMV
# (DC + MD + VA) retention rates.

library(haven)
library(dplyr)

# Configuration ---------------------------------------------------------------

ICPSR_INST_GEO_PATH  <- "Project Data/Data/CollegeMarketShares_state.dta"
ICPSR_INST_META_PATH <- "Project Data/Data/InstitutionFile.dta"
DMV_STATES           <- c("DC", "MD", "VA")
VALIDATION_TOLERANCE_PP <- 0.05

# Load data -------------------------------------------------------------------

for (p in c(ICPSR_INST_GEO_PATH, ICPSR_INST_META_PATH)) {
  if (!file.exists(p)) {
    stop(
      "Data file not found at: ", p, "\n",
      "Download openICPSR project 170381 V4 (https://doi.org/10.3886/E170381V4) ",
      "and see README.md."
    )
  }
}

inst_geo  <- read_dta(ICPSR_INST_GEO_PATH)
inst_meta <- read_dta(ICPSR_INST_META_PATH)

# Recode institution type from Stata-labelled IPEDS level and control ---------

inst_meta_clean <- inst_meta %>%
  as_factor() %>%
  mutate(
    iclevel = as.character(inst_iclevel),
    control = as.character(inst_control),
    inst_type = case_when(
      iclevel == "Four or more years" & control == "Public"                 ~ "4yr_public",
      iclevel == "Four or more years" & control == "Private not-for-profit" ~ "4yr_private_nonprofit",
      grepl("2 but less than 4", iclevel)                                   ~ "2yr",
      TRUE ~ paste(iclevel, control)
    )
  ) %>%
  select(unitid, inst_type)

inst_geo_full <- inst_geo %>%
  left_join(inst_meta_clean, by = "unitid")

# State-level retention -------------------------------------------------------

missing_home <- inst_geo_full %>%
  filter(!is.na(stabbr), !is.na(inst_type), geo_stabbr == stabbr, geo_count_state == 0) %>%
  distinct(unitid, instnm, stabbr)

if (nrow(missing_home) > 0) {
  warning(
    nrow(missing_home), " institution(s) have zero alumni counted in their home state:\n",
    paste0("  ", missing_home$instnm, " (", missing_home$stabbr, ")", collapse = "\n")
  )
}

# Denominator (alum_uscount) includes US alumni with unresolved location;
# excluding UNLOCATED from the numerator counts them as not retained.
inst_retention <- inst_geo_full %>%
  filter(!is.na(stabbr), !is.na(inst_type), geo_stabbr != "UNLOCATED") %>%
  group_by(unitid, inst_name = instnm, inst_state = stabbr, inst_type) %>%
  summarise(
    n_alumni_total        = first(alum_uscount),
    n_alumni_in_state     = sum(geo_count_state[geo_stabbr == stabbr], na.rm = TRUE),
    n_alumni_in_state_adj = sum(geo_count_state_adj[geo_stabbr == stabbr], na.rm = TRUE),
    .groups = "drop"
  )

state_retention <- inst_retention %>%
  group_by(state = inst_state, inst_type) %>%
  summarise(
    n_institutions        = n(),
    n_alumni_total        = sum(n_alumni_total),
    n_alumni_in_state     = sum(n_alumni_in_state),
    n_alumni_in_state_adj = sum(n_alumni_in_state_adj),
    retention_rate        = n_alumni_in_state / n_alumni_total,
    retention_rate_adj    = n_alumni_in_state_adj / n_alumni_total,
    .groups = "drop"
  )

# Validation 1: internal consistency vs. InstitutionFile.dta ------------------

ref_check <- inst_meta %>%
  zap_labels() %>%
  select(unitid, pginstate, pginstate_adj) %>%
  inner_join(inst_retention, by = "unitid") %>%
  mutate(
    diff_unadj = abs(100 * n_alumni_in_state     / n_alumni_total - pginstate),
    diff_adj   = abs(100 * n_alumni_in_state_adj / n_alumni_total - pginstate_adj)
  )

validation_summary <- data.frame(
  measure     = c("unadjusted vs pginstate", "adjusted vs pginstate_adj"),
  n_checked   = c(sum(!is.na(ref_check$diff_unadj)), sum(!is.na(ref_check$diff_adj))),
  n_mismatch  = c(sum(ref_check$diff_unadj > VALIDATION_TOLERANCE_PP, na.rm = TRUE),
                  sum(ref_check$diff_adj   > VALIDATION_TOLERANCE_PP, na.rm = TRUE)),
  max_diff_pp = c(suppressWarnings(max(ref_check$diff_unadj, na.rm = TRUE)),
                  suppressWarnings(max(ref_check$diff_adj,   na.rm = TRUE)))
)

if (any(validation_summary$n_mismatch > 0) || any(validation_summary$n_checked == 0)) {
  print(validation_summary)
  stop("Computed in-state shares differ from InstitutionFile.dta by more than ",
       VALIDATION_TOLERANCE_PP, " pp. Outputs not written.")
}

# Validation 2: published Appendix Figure A4 (Upjohn WP 23-393, p. 47) --------
# Figure prints truncated integer percentages; Panel B has no data for WY.

PUBLISHED_A4 <- rbind(
  data.frame(
    inst_type = "4yr_public",
    state = c("AK","AL","AR","AZ","CA","CO","CT","DC","DE","FL","GA","HI","IA","ID",
              "IL","IN","KS","KY","LA","MA","MD","ME","MI","MN","MO","MS","MT","NC",
              "ND","NE","NH","NJ","NM","NV","NY","OH","OK","OR","PA","RI","SC","SD",
              "TN","TX","UT","VA","VT","WA","WI","WV","WY"),
    published_pct = c(62,53,59,57,83,67,50,85,42,75,73,58,49,60,
                      67,55,38,58,66,74,55,65,66,72,66,43,53,69,
                      44,63,45,71,56,70,80,67,59,65,64,54,51,54,
                      71,81,72,47,37,74,62,27,39)
  ),
  data.frame(
    inst_type = "4yr_private_nonprofit",
    state = c("AK","AL","AR","AZ","CA","CO","CT","DC","DE","FL","GA","HI","IA","ID",
              "IL","IN","KS","KY","LA","MA","MD","ME","MI","MN","MO","MS","MT","NC",
              "ND","NE","NH","NJ","NM","NV","NY","OH","OK","OR","PA","RI","SC","SD",
              "TN","TX","UT","VA","VT","WA","WI","WV"),
    published_pct = c(53,48,46,46,72,56,49,45,70,51,51,42,46,37,
                      64,45,43,59,42,47,36,31,70,70,49,50,50,49,
                      54,49,30,64,22,38,63,60,56,54,52,23,56,56,
                      54,72,35,30,18,62,62,27)
  )
)

a4_check <- PUBLISHED_A4 %>%
  left_join(state_retention, by = c("state", "inst_type")) %>%
  mutate(
    computed_pct = 100 * retention_rate,
    pass         = !is.na(computed_pct) & floor(computed_pct) == published_pct
  )

if (!all(a4_check$pass)) {
  print(a4_check[!a4_check$pass, c("inst_type", "state", "published_pct", "computed_pct")])
  stop(sum(!a4_check$pass), " state rate(s) do not match Appendix Figure A4. Outputs not written.")
}

# Combined DMV retention ------------------------------------------------------

inst_geo_dmv <- inst_geo_full %>%
  filter(stabbr %in% DMV_STATES, !is.na(inst_type), geo_stabbr != "UNLOCATED")

for (s in DMV_STATES) {
  if (!any(inst_geo_dmv$stabbr == s, na.rm = TRUE)) {
    warning("No institutions from ", s, " found in the data.")
  }
}

dmv_inst_summary <- inst_geo_dmv %>%
  group_by(unitid, inst_name = instnm, state = stabbr, inst_type) %>%
  summarise(
    n_alumni_total      = first(alum_uscount),
    n_alumni_in_dmv     = sum(geo_count_state[geo_stabbr %in% DMV_STATES], na.rm = TRUE),
    n_alumni_in_dmv_adj = sum(geo_count_state_adj[geo_stabbr %in% DMV_STATES], na.rm = TRUE),
    .groups = "drop"
  )

dmv_overall <- dmv_inst_summary %>%
  summarise(
    n_institutions         = n(),
    n_alumni_total         = sum(n_alumni_total),
    n_alumni_in_dmv        = sum(n_alumni_in_dmv),
    n_alumni_in_dmv_adj    = sum(n_alumni_in_dmv_adj),
    dmv_retention_rate     = n_alumni_in_dmv / n_alumni_total,
    dmv_retention_rate_adj = n_alumni_in_dmv_adj / n_alumni_total
  )

dmv_by_type <- dmv_inst_summary %>%
  group_by(inst_type) %>%
  summarise(
    n_institutions         = n(),
    n_alumni_total         = sum(n_alumni_total),
    n_alumni_in_dmv        = sum(n_alumni_in_dmv),
    n_alumni_in_dmv_adj    = sum(n_alumni_in_dmv_adj),
    dmv_retention_rate     = n_alumni_in_dmv / n_alumni_total,
    dmv_retention_rate_adj = n_alumni_in_dmv_adj / n_alumni_total,
    .groups = "drop"
  )

dmv_by_institution <- dmv_inst_summary %>%
  mutate(
    dmv_retention_rate     = n_alumni_in_dmv / n_alumni_total,
    dmv_retention_rate_adj = n_alumni_in_dmv_adj / n_alumni_total
  ) %>%
  arrange(state, inst_type, desc(dmv_retention_rate))

# Write outputs and print summary ---------------------------------------------

dir.create("output", recursive = TRUE, showWarnings = FALSE)

state_retention_out <- state_retention %>%
  select(
    state, inst_type, n_institutions, retention_rate,
    n_alumni_total, n_alumni_in_state, retention_rate_adj, n_alumni_in_state_adj
  )
write.csv(state_retention_out, "output/state_retention.csv", row.names = FALSE, na = "")

dmv_by_institution_out <- dmv_by_institution %>%
  select(
    unitid, inst_name, state, inst_type, dmv_retention_rate,
    n_alumni_total, n_alumni_in_dmv, dmv_retention_rate_adj, n_alumni_in_dmv_adj
  )
write.csv(dmv_by_institution_out, "output/dmv_retention_by_institution.csv", row.names = FALSE, na = "")

dmv_state_overall <- state_retention %>%
  filter(state %in% DMV_STATES) %>%
  group_by(state) %>%
  summarise(
    retention_rate     = sum(n_alumni_in_state) / sum(n_alumni_total),
    retention_rate_adj = sum(n_alumni_in_state_adj) / sum(n_alumni_total),
    .groups = "drop"
  )

n_inst_pass <- sum(
  ref_check$diff_unadj <= VALIDATION_TOLERANCE_PP &
    ref_check$diff_adj <= VALIDATION_TOLERANCE_PP,
  na.rm = TRUE
)
cat(sprintf(
  "\nValidation: %d/%d institutions match InstitutionFile.dta; %d/%d match Figure A4.\n",
  n_inst_pass,
  nrow(ref_check),
  sum(a4_check$pass),
  nrow(a4_check)
))
cat(sprintf(
  "Combined DMV retention: %.1f%% unadjusted, %.1f%% adjusted (%d institutions, %d alumni)\n\n",
  dmv_overall$dmv_retention_rate * 100,
  dmv_overall$dmv_retention_rate_adj * 100,
  dmv_overall$n_institutions,
  dmv_overall$n_alumni_total
))

cat("DMV retention by institution type:\n")
print(
  dmv_by_type %>%
    transmute(
      inst_type,
      n_institutions,
      unadjusted = round(dmv_retention_rate * 100, 1),
      adjusted   = round(dmv_retention_rate_adj * 100, 1)
    ) %>%
    as.data.frame(),
  row.names = FALSE
)

cat("\nIn-state retention (DC, MD, VA):\n")
print(
  dmv_state_overall %>%
    transmute(
      state,
      unadjusted = round(retention_rate * 100, 1),
      adjusted   = round(retention_rate_adj * 100, 1)
    ) %>%
    as.data.frame(),
  row.names = FALSE
)
