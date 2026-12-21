suppressMessages(library(dplyr))
st <- haven::read_dta("Project Data/Data/CollegeMarketShares_state.dta")
m <- haven::read_dta("Project Data/Data/InstitutionFile.dta")
four <- m$unitid[haven::as_factor(m$inst_iclevel)=="Four or more years"]
net <- function(ids, share, denom) {
  s <- st %>% filter(unitid %in% ids)
  g <- s %>% filter(stabbr=="VA") %>% group_by(unitid) %>% summarise(a=first(alum_uscount), c=first(alum_uscovered))
  W <- sum(s$geo_count_state[s$geo_stabbr=="DC" & s$stabbr!="DC"]) # approx: DC-coded = Washington area for non-W colleges
  live_noW <- sum(s$geo_count_state_adj[s$geo_stabbr=="VA"]) - 0.4386*sum(s$geo_count_state[s$geo_stabbr=="DC"])
  d <- if (denom=="located") sum(g$c) else sum(g$a)
  100*(live_noW + share*sum(s$geo_count_state[s$geo_stabbr=="DC"]) - d)/d
}
cat("4yr unadj located (paper Fig 5):", with(list(s=st%>%filter(unitid%in%four)), { g<-s%>%filter(stabbr=="VA")%>%group_by(unitid)%>%summarise(c=first(alum_uscovered)); round(100*(sum(s$geo_count_state[s$geo_stabbr=="VA"])-sum(g$c))/sum(g$c),1)}), "\n")
all <- unique(st$unitid)
for (sh in c(0.3,0.377,0.378,0.4386,0.5)) cat("VA share", sh, " net located:", round(net(all,sh,"located"),1), " net all-alumni denom:", round(net(all,sh,"all"),1), "\n")
cat("PSEO cols:", grep("instate_|pseo", names(m), value=TRUE)[1:6], "\n")
cat("VA rows with ug_instate_1:", sum(!is.na(m$ug_instate_1) & m$stabbr=="VA"), " MD:", sum(!is.na(m$ug_instate_1) & m$stabbr=="MD"), " DC:", sum(!is.na(m$ug_instate_1) & m$stabbr=="DC"), "\n")
