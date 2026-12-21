# DMV retention breakdowns by college state, type, home metro area, destination
# states outside the DMV, largest colleges, and excluding Liberty / UMUC.

suppressMessages(library(dplyr))

D <- c("DC", "MD", "VA")

m <- haven::read_dta("Project Data/Data/InstitutionFile.dta") %>%
  filter(linkedin_flagd == 1) %>%
  haven::as_factor() %>%
  mutate(across(where(is.factor), as.character)) %>%
  mutate(
    type = case_when(
      inst_iclevel == "Four or more years" & inst_control == "Public" ~ "4yr public",
      inst_iclevel == "Four or more years" ~ "4yr private",
      TRUE ~ "2yr"
    ),
    pginmsa = as.numeric(pginmsa)
  )

st <- haven::read_dta("Project Data/Data/CollegeMarketShares_state.dta")

inst <- st %>%
  group_by(unitid) %>%
  summarise(
    tot     = first(alum_uscount),
    dmv     = sum(geo_count_state[geo_stabbr %in% D]),
    dmv_adj = sum(geo_count_state_adj[geo_stabbr %in% D]),
    unl     = sum(geo_count_state[geo_stabbr == "UNLOCATED"]),
    .groups = "drop"
  ) %>%
  inner_join(
    m %>% select(unitid, instnm, stabbr, type, area = ownnear_geo_text, pginmsa),
    by = "unitid"
  )

dmvi <- inst %>% filter(stabbr %in% D)
pct  <- function(x, y) round(100 * sum(x) / sum(y), 1)

cat("== 1. DMV retention by college state x type (unadj / adj) ==\n")
dmvi %>%
  group_by(stabbr, type) %>%
  summarise(
    colleges = n(),
    alumni   = sum(tot),
    dmv      = pct(dmv, tot),
    dmv_adj  = pct(dmv_adj, tot),
    .groups  = "drop"
  ) %>%
  as.data.frame() %>%
  print(row.names = FALSE)

cat("\n== 2. By college home area (DMV colleges) ==\n")
# Size benchmark: own-metro share predicted by log alumni of the area (areas with >= 10 colleges)
areas <- inst %>%
  filter(!is.na(pginmsa)) %>%
  group_by(area) %>%
  summarise(
    n      = n(),
    alumni = sum(tot),
    own    = sum(pginmsa * tot) / sum(tot),
    .groups = "drop"
  )
fit <- lm(own ~ log(alumni), data = areas %>% filter(n >= 10))

dmvi %>%
  filter(!is.na(pginmsa)) %>%
  group_by(area, stabbr) %>%
  summarise(
    colleges  = n(),
    alumni    = sum(tot),
    own_metro = sum(pginmsa * tot) / sum(tot),
    dmv       = pct(dmv, tot),
    dmv_adj   = pct(dmv_adj, tot),
    .groups   = "drop"
  ) %>%
  left_join(areas %>% select(area, area_alumni = alumni), by = "area") %>%
  mutate(
    pred_own = predict(fit, newdata = data.frame(alumni = area_alumni)),
    gap      = own_metro - pred_own
  ) %>%
  arrange(desc(alumni)) %>%
  mutate(across(c(own_metro, pred_own, gap), ~ round(., 1))) %>%
  select(-area_alumni) %>%
  as.data.frame() %>%
  print(row.names = FALSE)

cat("\n== 3. Top destination states outside DMV (share of each state's alumni) ==\n")
for (s in D) {
  ids <- dmvi$unitid[dmvi$stabbr == s]
  tot_s <- sum(dmvi$tot[dmvi$stabbr == s])
  dst <- st %>%
    filter(unitid %in% ids, !geo_stabbr %in% c(D, "UNLOCATED")) %>%
    group_by(geo_stabbr) %>%
    summarise(x = sum(geo_count_state_adj), .groups = "drop") %>%
    arrange(desc(x)) %>%
    head(6)
  cat(
    s, ": ",
    paste0(dst$geo_stabbr, " ", round(100 * dst$x / tot_s, 1), "%", collapse = ", "),
    " | unlocated ", pct(dmvi$unl[dmvi$stabbr == s], dmvi$tot[dmvi$stabbr == s]), "%\n",
    sep = ""
  )
}

cat("\n== 4. Largest DMV colleges by alumni: DMV share (adj) ==\n")
dmvi %>%
  arrange(desc(tot)) %>%
  head(15) %>%
  transmute(
    instnm, stabbr, type,
    alumni    = tot,
    dmv_adj   = round(100 * dmv_adj / tot, 1),
    own_metro = round(pginmsa, 1)
  ) %>%
  as.data.frame() %>%
  print(row.names = FALSE)

cat("\n== 5. Excluding Liberty and UMUC ==\n")
ex <- c("Liberty University", "University of Maryland-University College")
x <- dmvi %>% filter(!instnm %in% ex)
cat("All DMV: with", pct(dmvi$dmv_adj, dmvi$tot), "without", pct(x$dmv_adj, x$tot), "(adj)\n")
x %>%
  group_by(stabbr) %>%
  summarise(dmv = pct(dmv, tot), dmv_adj = pct(dmv_adj, tot), .groups = "drop") %>%
  as.data.frame() %>%
  print(row.names = FALSE)
x %>%
  group_by(stabbr, type) %>%
  summarise(dmv_adj = pct(dmv_adj, tot), .groups = "drop") %>%
  as.data.frame() %>%
  print(row.names = FALSE)

wm <- inst %>% filter(area == "Washington D.C. Metro Area", !is.na(pginmsa))
wm2 <- wm %>% filter(!instnm %in% ex)
cat(
  "Washington metro own-metro: with", round(sum(wm$pginmsa * wm$tot) / sum(wm$tot), 1),
  "without UMUC", round(sum(wm2$pginmsa * wm2$tot) / sum(wm2$tot), 1), "\n"
)
wm2 %>%
  group_by(stabbr) %>%
  summarise(
    colleges = n(),
    alumni   = sum(tot),
    own      = round(sum(pginmsa * tot) / sum(tot), 1),
    .groups  = "drop"
  ) %>%
  as.data.frame() %>%
  print(row.names = FALSE)
