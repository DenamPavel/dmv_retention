suppressMessages(library(dplyr))
m <- haven::read_dta("Project Data/Data/InstitutionFile.dta")
cat("in-state freshman cols:", names(m)[grepl("instate|frsh|fresh|resid|origin|ftft", names(m), ignore.case=TRUE)], "\n")
st <- haven::read_dta("Project Data/Data/CollegeMarketShares_state.dta")
grad <- st %>% group_by(unitid, stabbr) %>% summarise(tot=first(alum_uscount), cov=first(alum_uscovered), .groups="drop") %>% group_by(state=stabbr) %>% summarise(grad=sum(tot), grad_loc=sum(cov))
live <- st %>% filter(geo_stabbr!="UNLOCATED") %>% group_by(state=geo_stabbr) %>% summarise(live=sum(geo_count_state), live_adj=sum(geo_count_state_adj))
n <- grad %>% inner_join(live, by="state") %>%
  mutate(net_unadj = 100*(live-grad_loc)/grad_loc, net_adj = 100*(live_adj-grad_loc)/grad_loc,
         r_unadj = rank(net_unadj), r_adj = rank(net_adj))
cat("Net = (alumni of any US college living in state - state's colleges' located alumni) / located alumni, %\n")
cat("rank 1 = biggest net exporter, of", nrow(n), "\n")
print(as.data.frame(n %>% filter(state %in% c("VA","MD","DC")) %>% mutate(across(starts_with("net"), ~round(.,1)))), row.names=FALSE)
D <- c("DC","MD","VA")
g <- sum(n$grad_loc[n$state %in% D]); cat("DMV combined net: unadj", round(100*(sum(n$live[n$state %in% D])-g)/g,1), " adj", round(100*(sum(n$live_adj[n$state %in% D])-g)/g,1), "\n")
cat("median net adj:", round(median(n$net_adj),1), " median net unadj:", round(median(n$net_unadj),1), "\n"); cat("\nBottom 8 (adj):\n"); print(as.data.frame(n %>% arrange(net_adj) %>% head(8) %>% transmute(state, net_unadj=round(net_unadj,1), net_adj=round(net_adj,1))), row.names=FALSE)
cat("\nVA in-state counts: unadj live", n$live[n$state=="VA"], " adj live", round(n$live_adj[n$state=="VA"]), "\n")
# VA college alumni: where they are (adj), excluding Liberty
va <- st %>% filter(stabbr=="VA") %>% left_join(m %>% select(unitid, instnm2=instnm), by="unitid")
for (lab in c("all VA colleges","excluding Liberty")) {
  v <- if (lab=="all VA colleges") va else va %>% filter(instnm != "Liberty University")
  T <- v %>% group_by(unitid) %>% summarise(t=first(alum_uscount)) %>% pull(t) %>% sum()
  f <- function(g, col="geo_count_state_adj") round(100*sum(v[[col]][v$geo_stabbr %in% g])/T,1)
  cat(lab, ": VA", f("VA"), " MD", f("MD"), " DC", f("DC"), " rest of US", round(100 - f(c("VA","MD","DC")) - f("UNLOCATED","geo_count_state"),1), " unlocated", f("UNLOCATED","geo_count_state"), "(adj)\n")
}
