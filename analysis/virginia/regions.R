# Single-state and multi-state regional retention benchmarks (all college types pooled).

suppressMessages(library(dplyr))

s <- haven::read_dta("Project Data/Data/CollegeMarketShares_state.dta") %>%
  filter(geo_stabbr != "UNLOCATED")

tot <- s %>%
  group_by(unitid, stabbr) %>%
  summarise(tot = first(alum_uscount), .groups = "drop")

rate <- function(states, col) {
  t <- tot %>% filter(stabbr %in% states)
  n <- s %>%
    filter(stabbr %in% states, geo_stabbr %in% states) %>%
    summarise(x = sum(.data[[col]])) %>%
    pull(x)
  100 * n / sum(t$tot)
}

# Single-state in-state rates
states <- sort(unique(tot$stabbr))
one <- data.frame(
  state = states,
  unadj = sapply(states, rate, col = "geo_count_state"),
  adj   = sapply(states, rate, col = "geo_count_state_adj")
)
one$rank_unadj <- rank(-one$unadj)
one$rank_adj   <- rank(-one$adj)

nat_counts <- s %>%
  filter(geo_stabbr == stabbr) %>%
  group_by(unitid) %>%
  summarise(n = sum(geo_count_state), na = sum(geo_count_state_adj), .groups = "drop") %>%
  inner_join(tot, by = "unitid")

nat_u <- c(
  100 * sum(nat_counts$n)  / sum(nat_counts$tot),
  100 * sum(nat_counts$na) / sum(nat_counts$tot)
)

cat(
  "National in-state (unadj, adj):", round(nat_u, 1),
  " median state (unadj, adj):", round(median(one$unadj), 1), round(median(one$adj), 1), "\n"
)
one %>%
  filter(state %in% c("DC", "MD", "VA")) %>%
  mutate(across(c(unadj, adj), ~ round(., 1))) %>%
  print(row.names = FALSE)

cat("\nLowest 12 states, adjusted:\n")
one %>%
  arrange(adj) %>%
  head(12) %>%
  mutate(across(c(unadj, adj), ~ round(., 1))) %>%
  print(row.names = FALSE)

regions <- list(
  DMV        = c("DC", "MD", "VA"),
  `NY-NJ-CT` = c("NY", "NJ", "CT"),
  `PA-NJ-DE` = c("PA", "NJ", "DE"),
  `MA-NH-RI` = c("MA", "NH", "RI"),
  `IL-IN-WI` = c("IL", "IN", "WI"),
  `MO-KS`    = c("MO", "KS"),
  `OR-WA`    = c("OR", "WA"),
  `OH-KY-IN` = c("OH", "KY", "IN"),
  `TN-GA-AL` = c("TN", "GA", "AL"),
  `NC-SC`    = c("NC", "SC")
)

cat("\nMulti-state regions, share staying anywhere in region:\n")
data.frame(
  region = names(regions),
  unadj  = round(sapply(regions, rate, col = "geo_count_state"), 1),
  adj    = round(sapply(regions, rate, col = "geo_count_state_adj"), 1)
) %>%
  print(row.names = FALSE)

cat("\nLarge single states for reference (adj):\n")
print(round(setNames(one$adj, one$state)[c("CA", "TX", "FL", "NY", "PA", "IL", "OH", "GA", "NC", "MI")], 1))
