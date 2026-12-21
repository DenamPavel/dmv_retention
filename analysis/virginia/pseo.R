# Census PSEO in-state employment for Virginia institutions (InstitutionFile.dta).
# ug_instate_k / ug_grads_k = share of employed undergraduate completers working
# in-state k years after completion (location is employer's state).

suppressMessages(library(dplyr))

all_pseo <- haven::read_dta("Project Data/Data/InstitutionFile.dta") %>%
  haven::zap_labels() %>%
  filter(!is.na(ug_instate_1))

va_pseo <- all_pseo %>% filter(stabbr == "VA")

share <- function(d, k) {
  num <- d[[paste0("ug_instate_", k)]]
  den <- d[[paste0("ug_grads_", k)]]
  ok  <- !is.na(num) & !is.na(den)
  round(100 * sum(num[ok]) / sum(den[ok]), 1)
}

cat("Institutions:", nrow(va_pseo), "\n")
cat("All VA, 1/5/10 years:", sapply(c(1, 5, 10), share, d = va_pseo), "\n")
cat("Excluding Liberty:   ", sapply(c(1, 5, 10), share, d = filter(va_pseo, instnm != "Liberty University")), "\n")
liberty <- filter(va_pseo, instnm == "Liberty University")
cat("Liberty, 1 year:", round(100 * liberty$ug_instate_1 / liberty$ug_grads_1, 1), "\n")

# Benchmark across all states with PSEO coverage in the file (coverage varies by state).
bench <- all_pseo %>%
  group_by(stabbr) %>%
  group_modify(~ data.frame(
    n   = nrow(.x),
    y1  = share(.x, 1),
    y5  = share(.x, 5),
    y10 = share(.x, 10)
  )) %>%
  ungroup() %>%
  arrange(desc(y1))

print(as.data.frame(bench), row.names = FALSE)
cat("Median state, 1/5/10:", median(bench$y1), median(bench$y5), median(bench$y10), "\n")
