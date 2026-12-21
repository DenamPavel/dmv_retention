suppressMessages(library(dplyr))
m <- haven::read_dta("Project Data/Data/InstitutionFile.dta") %>% haven::zap_labels() %>% filter(linkedin_flagd == 1)
s <- haven::read_dta("Project Data/Data/CollegeMarketShares_state.dta") %>% group_by(unitid) %>% summarise(tot = first(alum_uscount))
d <- m %>% inner_join(s, by = "unitid") %>% filter(!is.na(pginmsa))
cat("pginmsa range:", range(d$pginmsa), "\n")
a <- d %>% group_by(area = ownnear_geo_text) %>%
  summarise(colleges = n(), alumni = sum(tot), own_metro = sum(pginmsa * tot) / sum(tot), .groups = "drop") %>%
  arrange(desc(alumni))
cat("National pooled own-metro share:", round(sum(d$pginmsa*d$tot)/sum(d$tot),1), "\n\n")
top <- a %>% head(30) %>% mutate(own_metro = round(own_metro, 1), rank = rank(-own_metro))
print(as.data.frame(top), row.names = FALSE)
cat("\nPearson r, log alumni vs own-metro share (areas with >=10 colleges):",
    with(a %>% filter(colleges >= 10), round(cor(log(alumni), own_metro), 2)), "\n")
a2 <- a %>% filter(colleges >= 10)
fit <- lm(own_metro ~ log(alumni), data = a2)
w <- a2 %>% filter(area == "Washington D.C. Metro Area")
cat("Washington predicted by size:", round(predict(fit, w),1), " actual:", round(w$own_metro,1), " n areas:", nrow(a2), "\n")
big <- a$area[1:30]
d2 <- d %>% filter(ownnear_geo_text %in% big) %>% mutate(grp = ifelse(ownnear_geo_text=="Washington D.C. Metro Area","Washington","Other top-30"),
  ctl = as.character(haven::as_factor(haven::read_dta("Project Data/Data/InstitutionFile.dta")$inst_control[match(unitid, haven::read_dta("Project Data/Data/InstitutionFile.dta")$unitid)])))
print(d2 %>% group_by(grp, ctl) %>% summarise(colleges=n(), alumni_share=sum(tot), own=round(sum(pginmsa*tot)/sum(tot),1), .groups="drop") %>% group_by(grp) %>% mutate(alumni_share=round(100*alumni_share/sum(alumni_share),1)))
