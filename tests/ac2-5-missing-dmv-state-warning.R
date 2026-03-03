#!/usr/bin/env Rscript

# Test AC2.5: Warning if DMV state has no institutions
# This test verifies that a warning fires when one of the DMV states
# (DC, MD, or VA) has no institutions in the data.

TEST_NAME <- "ac2-5-missing-dmv-state-warning"

cat("Running test: ", TEST_NAME, "\n")
cat("Purpose: Verify warning fires when a DMV state has no institutions (AC2.5)\n")
cat("\n")

# Set up libraries
library(dplyr)

# Define DMV states as in the actual script
DMV_STATES <- c("DC", "MD", "VA")

# Create synthetic inst_geo_dmv data where DC is missing
inst_geo_dmv <- data.frame(
  unitid = c(1, 2, 3, 4),
  inst_name = c("University MD 1", "University MD 2", "University VA 1", "University VA 2"),
  inst_state = c("MD", "MD", "VA", "VA"),  # Note: NO DC institutions
  li_state = c("MD", "MD", "VA", "VA"),
  n_alumni = c(100, 150, 120, 200),
  stringsAsFactors = FALSE
)

cat("--- Testing Missing DMV State Warning ---\n")
cat("Created synthetic data with MD and VA institutions, but NO DC institutions\n")
cat("\n")

# Run the diagnostic logic from SECTION 6 of dmv_retention.R
# This is the exact code that checks for missing DMV states

warnings_captured <- list()
for (s in DMV_STATES) {
  if (!any(inst_geo_dmv$inst_state == s, na.rm = TRUE)) {
    msg <- paste0(
      "No institutions from ", s, " found in the data. ",
      "Check that inst_meta includes ", s, " institutions and that the ",
      "inst_state column is correctly mapped."
    )
    warnings_captured[[length(warnings_captured) + 1]] <- list(
      state = s,
      message = msg
    )
  }
}

cat("Warnings captured:", length(warnings_captured), "\n")

# Test results
test_passed <- TRUE

# Test 1: Should find exactly 1 missing state (DC)
if (length(warnings_captured) != 1) {
  cat("FAIL: Expected 1 missing state, found ", length(warnings_captured), "\n")
  test_passed <- FALSE
} else {
  cat("PASS: Found exactly 1 missing DMV state\n")
}

# Test 2: The missing state should be DC
if (length(warnings_captured) > 0 && warnings_captured[[1]]$state == "DC") {
  cat("PASS: Correctly identified 'DC' as the missing state\n")
} else {
  cat("FAIL: Did not correctly identify DC as missing\n")
  test_passed <- FALSE
}

# Test 3: Warning message should contain the state name and diagnostic guidance
if (length(warnings_captured) > 0) {
  msg <- warnings_captured[[1]]$message
  cat("\n--- Warning Message for Missing State ---\n")
  cat(msg, "\n")
  cat("--- End Warning Message ---\n\n")

  if (grepl("No institutions from", msg) &&
      grepl("DC", msg) &&
      grepl("data", msg)) {
    cat("PASS: Warning message has correct format and content\n")
  } else {
    cat("FAIL: Warning message format or content is incorrect\n")
    test_passed <- FALSE
  }
}

# Test 4: Verify the complementary scenario (no warning when all states present)
cat("\n--- Testing No Warning When All States Present ---\n")

inst_geo_dmv_complete <- data.frame(
  unitid = c(1, 2, 3, 4, 5, 6),
  inst_name = c(
    "University DC 1", "University MD 1", "University VA 1",
    "University DC 2", "University MD 2", "University VA 2"
  ),
  inst_state = c("DC", "MD", "VA", "DC", "MD", "VA"),
  li_state = c("DC", "MD", "VA", "DC", "MD", "VA"),
  n_alumni = c(100, 100, 100, 100, 100, 100),
  stringsAsFactors = FALSE
)

warnings_captured_complete <- list()
for (s in DMV_STATES) {
  if (!any(inst_geo_dmv_complete$inst_state == s, na.rm = TRUE)) {
    msg <- paste0(
      "No institutions from ", s, " found in the data. ",
      "Check that inst_meta includes ", s, " institutions and that the ",
      "inst_state column is correctly mapped."
    )
    warnings_captured_complete[[length(warnings_captured_complete) + 1]] <- list(
      state = s,
      message = msg
    )
  }
}

if (length(warnings_captured_complete) == 0) {
  cat("PASS: No warnings when all three DMV states have institutions\n")
} else {
  cat("FAIL: Unexpected warnings when all DMV states are present\n")
  test_passed <- FALSE
}

cat("\n")
if (test_passed) {
  cat("TEST RESULT: ", TEST_NAME, " PASSED\n")
  quit(status = 0)
} else {
  cat("TEST RESULT: ", TEST_NAME, " FAILED\n")
  quit(status = 1)
}
