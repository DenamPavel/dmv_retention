# Census PSEO in-state employment for Virginia institutions (InstitutionFile.dta).
# ug_instate_k / ug_grads_k = share of employed undergraduate completers working in-state
# k years after completion. Location is the employer's state.
suppressMessages(library(dplyr))
m <- haven::read_dta("Project Data/Data/InstitutionFile.dta") %>% haven::zap_labels() %>%
  filter(stabbr == "VA", !is.na(ug_instate_1))
share <- function(d, k) {
  num <- d[[paste0("ug_instate_", k)]]; den <- d[[paste0("ug_grads_", k)]]
  ok <- !is.na(num) & !is.na(den); round(100 * sum(num[ok]) / sum(den[ok]), 1)
}
cat("Institutions:", nrow(m), "\n")
cat("All VA, 1/5/10 years:", sapply(c(1, 5, 10), share, d = m), "\n")
cat("Excluding Liberty:   ", sapply(c(1, 5, 10), share, d = filter(m, instnm != "Liberty University")), "\n")
l <- filter(m, instnm == "Liberty University"); cat("Liberty, 1 year:", round(100 * l$ug_instate_1 / l$ug_grads_1, 1), "\n")

# Benchmark: every state with PSEO coverage in the file (states differ in which
# institutions report, so treat this as rough).
all <- haven::read_dta("Project Data/Data/InstitutionFile.dta") %>% haven::zap_labels() %>% filter(!is.na(ug_instate_1))
b <- all %>% group_by(stabbr) %>% group_modify(~ data.frame(n = nrow(.x), y1 = share(.x, 1), y5 = share(.x, 5), y10 = share(.x, 10))) %>% ungroup() %>% arrange(desc(y1))
print(as.data.frame(b), row.names = FALSE)
cat("Median state, 1/5/10:", median(b$y1), median(b$y5), median(b$y10), "\n")
