# Sensitivity of Virginia's net graduate migration to Virginia's assumed share
# of Washington-area graduates (and replication of paper Figure 5).

suppressMessages(library(dplyr))

st <- haven::read_dta("Project Data/Data/CollegeMarketShares_state.dta")
m  <- haven::read_dta("Project Data/Data/InstitutionFile.dta")

four_yr_ids <- m$unitid[haven::as_factor(m$inst_iclevel) == "Four or more years"]

net_va <- function(ids, va_wash_share, denom) {
  s <- st %>% filter(unitid %in% ids)
  g <- s %>%
    filter(stabbr == "VA") %>%
    group_by(unitid) %>%
    summarise(a = first(alum_uscount), c = first(alum_uscovered), .groups = "drop")
  dc_total <- sum(s$geo_count_state[s$geo_stabbr == "DC"])
  live_no_wash <- sum(s$geo_count_state_adj[s$geo_stabbr == "VA"]) - 0.4386 * dc_total
  d <- if (denom == "located") sum(g$c) else sum(g$a)
  100 * (live_no_wash + va_wash_share * dc_total - d) / d
}

fig5_va <- st %>%
  filter(unitid %in% four_yr_ids) %>%
  {
    g <- filter(., stabbr == "VA") %>%
      group_by(unitid) %>%
      summarise(c = first(alum_uscovered), .groups = "drop")
    round(100 * (sum(.$geo_count_state[.$geo_stabbr == "VA"]) - sum(g$c)) / sum(g$c), 1)
  }
cat("4yr unadj located (paper Fig 5):", fig5_va, "\n")

all_ids <- unique(st$unitid)
for (sh in c(0.3, 0.377, 0.378, 0.4386, 0.5)) {
  cat(
    "VA share", sh,
    " net located:", round(net_va(all_ids, sh, "located"), 1),
    " net all-alumni denom:", round(net_va(all_ids, sh, "all"), 1), "\n"
  )
}
