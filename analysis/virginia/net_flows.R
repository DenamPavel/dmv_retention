# State net graduate migration (located alumni living in state vs. produced by
# state's colleges) and destination shares for Virginia colleges.

suppressMessages(library(dplyr))

st <- haven::read_dta("Project Data/Data/CollegeMarketShares_state.dta")

grad <- st %>%
  group_by(unitid, stabbr) %>%
  summarise(tot = first(alum_uscount), cov = first(alum_uscovered), .groups = "drop") %>%
  group_by(state = stabbr) %>%
  summarise(grad = sum(tot), grad_loc = sum(cov), .groups = "drop")

live <- st %>%
  filter(geo_stabbr != "UNLOCATED") %>%
  group_by(state = geo_stabbr) %>%
  summarise(
    live     = sum(geo_count_state),
    live_adj = sum(geo_count_state_adj),
    .groups  = "drop"
  )

net <- grad %>%
  inner_join(live, by = "state") %>%
  mutate(
    net_unadj = 100 * (live - grad_loc) / grad_loc,
    net_adj   = 100 * (live_adj - grad_loc) / grad_loc,
    r_unadj   = rank(net_unadj),
    r_adj     = rank(net_adj)
  )

cat("Net = (alumni of any US college living in state - state's colleges' located alumni) / located alumni, %\n")
cat("rank 1 = biggest net exporter, of", nrow(net), "\n")
net %>%
  filter(state %in% c("VA", "MD", "DC")) %>%
  mutate(across(starts_with("net"), ~ round(., 1))) %>%
  as.data.frame() %>%
  print(row.names = FALSE)

D <- c("DC", "MD", "VA")
g_dmv <- sum(net$grad_loc[net$state %in% D])
cat(
  "DMV combined net: unadj", round(100 * (sum(net$live[net$state %in% D]) - g_dmv) / g_dmv, 1),
  " adj", round(100 * (sum(net$live_adj[net$state %in% D]) - g_dmv) / g_dmv, 1), "\n"
)
cat(
  "median net adj:", round(median(net$net_adj), 1),
  " median net unadj:", round(median(net$net_unadj), 1), "\n"
)

cat("\nBottom 8 (adj):\n")
net %>%
  arrange(net_adj) %>%
  head(8) %>%
  transmute(state, net_unadj = round(net_unadj, 1), net_adj = round(net_adj, 1)) %>%
  as.data.frame() %>%
  print(row.names = FALSE)

cat(
  "\nVA in-state counts: unadj live", net$live[net$state == "VA"],
  " adj live", round(net$live_adj[net$state == "VA"]), "\n"
)

# Virginia college alumni destinations (adj), with and without Liberty
va <- st %>% filter(stabbr == "VA")
for (lab in c("all VA colleges", "excluding Liberty")) {
  v <- if (lab == "all VA colleges") va else va %>% filter(instnm != "Liberty University")
  tot_va <- v %>% group_by(unitid) %>% summarise(t = first(alum_uscount), .groups = "drop") %>% pull(t) %>% sum()
  share <- function(g, col = "geo_count_state_adj") round(100 * sum(v[[col]][v$geo_stabbr %in% g]) / tot_va, 1)
  cat(
    lab, ": VA", share("VA"), " MD", share("MD"), " DC", share("DC"),
    " rest of US", round(100 - share(c("VA", "MD", "DC")) - share("UNLOCATED", "geo_count_state"), 1),
    " unlocated", share("UNLOCATED", "geo_count_state"), "(adj)\n"
  )
}
