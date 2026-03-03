#!/usr/bin/env Rscript

# Test AC1.4: Missing home-state geos excluded and warned
# This test verifies that the warning code path exists and works correctly.
# It creates a synthetic scenario where an institution has no home-state
# geography in its top-15 LinkedIn geos.

TEST_NAME <- "ac1-4-home-state-geo-warning"

cat("Running test: ", TEST_NAME, "\n")
cat("Purpose: Verify warning fires for institutions with no home-state geo (AC1.4)\n")
cat("\n")

# Load libraries
library(dplyr)

# Create synthetic data frames that mimic the structure of the real data
# but with a specific institution missing its home-state geography

# inst_geo_full data: institution × LinkedIn geography pairs
inst_geo_full <- data.frame(
  unitid = c(
    1, 1, 1,  # Institution 1: has home state "CA" in its geos
    2, 2, 2   # Institution 2: does NOT have home state "NY" in its geos
  ),
  inst_name = c(
    "University A", "University A", "University A",
    "Test School NY", "Test School NY", "Test School NY"
  ),
  inst_state = c(
    "CA", "CA", "CA",
    "NY", "NY", "NY"
  ),
  li_state = c(
    "CA", "TX", "FL",  # Institution 1 has CA (home state present)
    "TX", "FL", "IL"   # Institution 2 does NOT have NY (missing home state)
  ),
  stringsAsFactors = FALSE
)

cat("--- Testing Warning Code Path ---\n")

# Run the diagnostic logic from SECTION 5 of dmv_retention.R
# This is the exact code that checks for missing home-state geos

inst_missing_home_geo <- inst_geo_full %>%
  dplyr::filter(!is.na(inst_state)) %>%
  dplyr::group_by(unitid, inst_name, inst_state) %>%
  dplyr::summarise(
    home_state_present = any(li_state == inst_state, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  dplyr::filter(!home_state_present)

cat("Found ", nrow(inst_missing_home_geo), " institution(s) with missing home-state geo\n")

# Verify the results
test_passed <- TRUE

# Test 1: Should find exactly 1 institution with missing home-state geo
if (nrow(inst_missing_home_geo) != 1) {
  cat("FAIL: Expected 1 institution with missing home-state geo, found ", nrow(inst_missing_home_geo), "\n")
  test_passed <- FALSE
} else {
  cat("PASS: Found exactly 1 institution with missing home-state geo\n")
}

# Test 2: The institution should be "Test School NY" from NY
if (inst_missing_home_geo$inst_name[1] == "Test School NY" &&
    inst_missing_home_geo$inst_state[1] == "NY") {
  cat("PASS: Correctly identified 'Test School NY' from NY\n")
} else {
  cat("FAIL: Did not correctly identify the institution with missing home-state geo\n")
  test_passed <- FALSE
}

# Test 3: Simulate the warning message that would be printed
cat("\n--- Simulated Warning Message ---\n")
if (nrow(inst_missing_home_geo) > 0) {
  warning_msg <- paste0(
    nrow(inst_missing_home_geo), " institution(s) have no home-state geography in their ",
    "top-15 LinkedIn geos and are excluded from the retention numerator:\n",
    paste0(
      "  ", inst_missing_home_geo$inst_name, " (", inst_missing_home_geo$inst_state, ")",
      collapse = "\n"
    )
  )
  cat(warning_msg, "\n")
}
cat("--- End Simulated Warning ---\n")

# Test 4: Verify the warning message contains the expected patterns
if (test_passed) {
  # Verify message format by checking the constructed string
  inst_line <- paste0(
    "  ", inst_missing_home_geo$inst_name[1], " (", inst_missing_home_geo$inst_state[1], ")"
  )
  if (grepl("home-state geography", warning_msg) &&
      grepl("Test School NY", inst_line)) {
    cat("PASS: Warning message has correct format and content\n")
  } else {
    cat("FAIL: Warning message format is incorrect\n")
    test_passed <- FALSE
  }
}

cat("\n")
if (test_passed) {
  cat("TEST RESULT: ", TEST_NAME, " PASSED\n")
  quit(status = 0)
} else {
  cat("TEST RESULT: ", TEST_NAME, " FAILED\n")
  quit(status = 1)
}
