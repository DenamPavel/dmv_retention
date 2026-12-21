# Bounds on Virginia's true in-state retention rate under extreme allocations
# of Washington-area alumni (0% vs. 100% living in Virginia).
# Requires CollegeMarketShares_substate.dta in addition to the state file.

suppressMessages(library(dplyr))

st  <- haven::read_dta("Project Data/Data/CollegeMarketShares_state.dta")
sub <- haven::read_dta("Project Data/Data/CollegeMarketShares_substate.dta")

# VA allocation factor for the Washington area, recovered from Georgetown (DC),
# where all VA adjusted counts come from the Washington metro area.
g <- st %>% filter(unitid == 131496)
f <- g$geo_count_state_adj[g$geo_stabbr == "VA"] / g$geo_count_state[g$geo_stabbr == "DC"]
cat("VA share of Washington-area allocation:", round(f, 4), "\n")

va <- st %>% filter(stabbr == "VA")
wash_counts <- sub %>%
  filter(stabbr == "VA", geo_text == "Washington D.C. Metro Area") %>%
  select(unitid, W = geo_count)

x <- va %>%
  group_by(unitid, instnm) %>%
  summarise(
    tot      = first(alum_uscount),
    va_adj   = sum(geo_count_state_adj[geo_stabbr == "VA"]),
    va_unadj = sum(geo_count_state[geo_stabbr == "VA"]),
    .groups  = "drop"
  ) %>%
  left_join(wash_counts, by = "unitid") %>%
  mutate(
    W     = coalesce(W, 0),
    lower = va_adj - f * W,
    upper = lower + W
  )

for (lab in c("all", "no Liberty")) {
  y <- if (lab == "all") x else x %>% filter(instnm != "Liberty University")
  cat(
    lab,
    ": unadj", round(100 * sum(y$va_unadj) / sum(y$tot), 1),
    " adj", round(100 * sum(y$va_adj) / sum(y$tot), 1),
    " bounds [", round(100 * sum(y$lower) / sum(y$tot), 1), ",",
    round(100 * sum(y$upper) / sum(y$tot), 1), "]",
    " Washington-area share", round(100 * sum(y$W) / sum(y$tot), 1), "\n"
  )
}
