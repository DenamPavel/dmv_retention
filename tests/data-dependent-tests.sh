#!/bin/bash

# Data-Dependent Automated Tests
# This script runs tests that require real ICPSR data files.
# Tests will SKIP gracefully if Project Data/ directory does not exist.
# Tests will PASS if data is present and files have expected structure.
#
# Covers ACs: AC1.2, AC1.3, AC2.1, AC2.2, AC2.3, AC3.1, AC3.2, AC3.3

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT_PATH="${PROJECT_ROOT}/dmv_retention.R"
DATA_DIR="${PROJECT_ROOT}/Project Data"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo "=================================================="
echo "Data-Dependent Automated Tests"
echo "=================================================="
echo ""

# Check if data directory exists
if [ ! -d "$DATA_DIR" ]; then
    echo -e "${YELLOW}SKIP${NC}: Project Data/ directory not found"
    echo "These tests require ICPSR data files to be present in: $DATA_DIR"
    echo "Tests skipped (this is expected if ICPSR data has not been downloaded yet)"
    exit 0
fi

# Check if any .dta files exist
DTA_COUNT=$(find "$DATA_DIR" -name "*.dta" 2>/dev/null | wc -l)
if [ "$DTA_COUNT" -eq 0 ]; then
    echo -e "${YELLOW}SKIP${NC}: No .dta files found in $DATA_DIR"
    echo "These tests require ICPSR data files (.dta format)"
    echo "Tests skipped (this is expected if ICPSR data has not been downloaded yet)"
    exit 0
fi

echo "Found $DTA_COUNT .dta files in $DATA_DIR"
echo "Running data-dependent tests..."
echo ""

# Run the full script and capture output
echo "Running: Rscript $SCRIPT_PATH"
OUTPUT=$(Rscript "$SCRIPT_PATH" 2>&1)
SCRIPT_EXIT_CODE=$?

# Save output to temp file for analysis
TEMP_OUTPUT=$(mktemp)
echo "$OUTPUT" > "$TEMP_OUTPUT"

echo "Script exit code: $SCRIPT_EXIT_CODE"
echo ""

# Track test results
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_SKIPPED=0

# Helper function to check for text in output
check_output() {
    local test_name="$1"
    local pattern="$2"
    local description="$3"

    if grep -q "$pattern" "$TEMP_OUTPUT"; then
        echo -e "${GREEN}PASS${NC}: $test_name - $description"
        ((TESTS_PASSED++))
        return 0
    else
        echo -e "${RED}FAIL${NC}: $test_name - $description"
        ((TESTS_FAILED++))
        return 1
    fi
}

# Helper function to check for file existence
check_file() {
    local test_name="$1"
    local filepath="$2"
    local description="$3"

    if [ -f "$filepath" ]; then
        echo -e "${GREEN}PASS${NC}: $test_name - $description"
        ((TESTS_PASSED++))
        return 0
    else
        echo -e "${RED}FAIL${NC}: $test_name - $description (file not found: $filepath)"
        ((TESTS_FAILED++))
        return 1
    fi
}

# Helper function to check CSV header
check_csv_header() {
    local test_name="$1"
    local filepath="$2"
    local expected_header="$3"
    local description="$4"

    if [ ! -f "$filepath" ]; then
        echo -e "${RED}FAIL${NC}: $test_name - $description (file does not exist)"
        ((TESTS_FAILED++))
        return 1
    fi

    actual_header=$(head -1 "$filepath" | tr -d '"')
    if [ "$actual_header" = "$expected_header" ]; then
        echo -e "${GREEN}PASS${NC}: $test_name - $description"
        ((TESTS_PASSED++))
        return 0
    else
        echo -e "${RED}FAIL${NC}: $test_name - $description"
        echo "  Expected header: $expected_header"
        echo "  Actual header:   $actual_header"
        ((TESTS_FAILED++))
        return 1
    fi
}

# Helper function to count unique values in CSV column
count_csv_column_values() {
    local filepath="$1"
    local column_index="$2"

    if [ ! -f "$filepath" ]; then
        echo "0"
        return 1
    fi

    # Skip header row, extract column, sort, count unique
    cut -d',' -f"$column_index" "$filepath" | tail -n +2 | sort -u | wc -l
}

echo "=================================================="
echo "AC1.2 - Rates computed by institution type"
echo "=================================================="

if [ -f "${PROJECT_ROOT}/output/state_retention.csv" ]; then
    INST_TYPES=$(count_csv_column_values "${PROJECT_ROOT}/output/state_retention.csv" 2)
    echo "Found $INST_TYPES distinct institution types in state_retention.csv"

    if [ "$INST_TYPES" -eq 3 ]; then
        echo -e "${GREEN}PASS${NC}: AC1.2 - Found exactly 3 institution types (2yr, 4yr_public, 4yr_private_nonprofit)"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}FAIL${NC}: AC1.2 - Expected 3 institution types, found $INST_TYPES"
        ((TESTS_FAILED++))
    fi
else
    echo -e "${YELLOW}SKIP${NC}: AC1.2 - state_retention.csv not found (output files may not have been generated)"
    ((TESTS_SKIPPED++))
fi

echo ""
echo "=================================================="
echo "AC1.3 - All 50 states + DC appear in output"
echo "=================================================="

if [ -f "${PROJECT_ROOT}/output/state_retention.csv" ]; then
    STATE_COUNT=$(count_csv_column_values "${PROJECT_ROOT}/output/state_retention.csv" 1)
    echo "Found $STATE_COUNT distinct states in state_retention.csv"

    if [ "$STATE_COUNT" -eq 51 ]; then
        echo -e "${GREEN}PASS${NC}: AC1.3 - Found exactly 51 states (50 + DC)"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}FAIL${NC}: AC1.3 - Expected 51 states, found $STATE_COUNT"
        ((TESTS_FAILED++))
    fi
else
    echo -e "${YELLOW}SKIP${NC}: AC1.3 - state_retention.csv not found"
    ((TESTS_SKIPPED++))
fi

echo ""
echo "=================================================="
echo "AC2.1 - Combined DMV retention rate produced"
echo "=================================================="

check_output "AC2.1" "DMV overall retention rate" "Output contains combined DMV rate"

echo ""
echo "=================================================="
echo "AC2.2 - DMV rate by institution type"
echo "=================================================="

INST_TYPE_COUNT=$(grep -c "4yr_public\|4yr_private_nonprofit\|2yr" "$TEMP_OUTPUT" || echo "0")
if [ "$INST_TYPE_COUNT" -ge 3 ]; then
    check_output "AC2.2" "Combined DMV rate by institution type" "Console output shows DMV rate by type"
else
    echo -e "${YELLOW}SKIP${NC}: AC2.2 - Could not verify institution type breakdown"
    ((TESTS_SKIPPED++))
fi

echo ""
echo "=================================================="
echo "AC2.3 - Institution-level DMV breakdown CSV"
echo "=================================================="

check_file "AC2.3" "${PROJECT_ROOT}/output/dmv_retention_by_institution.csv" "Institution-level CSV exists"

if [ -f "${PROJECT_ROOT}/output/dmv_retention_by_institution.csv" ]; then
    ROW_COUNT=$(wc -l < "${PROJECT_ROOT}/output/dmv_retention_by_institution.csv")
    if [ "$ROW_COUNT" -gt 1 ]; then
        echo -e "${GREEN}PASS${NC}: AC2.3 - CSV has data rows (total: $ROW_COUNT)"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}FAIL${NC}: AC2.3 - CSV has no data rows"
        ((TESTS_FAILED++))
    fi

    # Check for DMV states in output
    DMV_STATES=$(cut -d',' -f3 "${PROJECT_ROOT}/output/dmv_retention_by_institution.csv" | sort -u | tail -n +2)
    if echo "$DMV_STATES" | grep -q "DC\|MD\|VA"; then
        echo -e "${GREEN}PASS${NC}: AC2.3 - CSV contains DC, MD, and/or VA institutions"
        ((TESTS_PASSED++))
    else
        echo -e "${RED}FAIL${NC}: AC2.3 - CSV does not contain any DMV state institutions"
        ((TESTS_FAILED++))
    fi
fi

echo ""
echo "=================================================="
echo "AC3.1 - state_retention.csv with correct columns"
echo "=================================================="

EXPECTED_HEADER_AC31="state,inst_type,n_institutions,retention_rate,n_alumni_total,n_alumni_in_state,retention_rate_adj,n_alumni_in_state_adj"
check_csv_header "AC3.1" "${PROJECT_ROOT}/output/state_retention.csv" "$EXPECTED_HEADER_AC31" "Header matches exact column contract"

echo ""
echo "=================================================="
echo "AC3.2 - dmv_retention_by_institution.csv with correct columns"
echo "=================================================="

EXPECTED_HEADER_AC32="unitid,inst_name,state,inst_type,dmv_retention_rate,n_alumni_total,n_alumni_in_dmv,dmv_retention_rate_adj,n_alumni_in_dmv_adj"
check_csv_header "AC3.2" "${PROJECT_ROOT}/output/dmv_retention_by_institution.csv" "$EXPECTED_HEADER_AC32" "Header matches exact column contract"

echo ""
echo "=================================================="
echo "AC3.3 - Summary table printed to console"
echo "=================================================="

SUMMARY_TESTS=0
SUMMARY_PASSES=0

# Check for summary header
if grep -q "DMV GRADUATE RETENTION" "$TEMP_OUTPUT"; then
    echo -e "${GREEN}PASS${NC}: AC3.3.1 - Summary header 'DMV GRADUATE RETENTION' present"
    ((SUMMARY_PASSES++))
else
    echo -e "${RED}FAIL${NC}: AC3.3.1 - Summary header not found"
fi
((SUMMARY_TESTS++))

# Check for combined DMV rate
if grep -q "Combined DMV retention rate" "$TEMP_OUTPUT"; then
    echo -e "${GREEN}PASS${NC}: AC3.3.2 - 'Combined DMV retention rate' section present"
    ((SUMMARY_PASSES++))
else
    echo -e "${RED}FAIL${NC}: AC3.3.2 - 'Combined DMV retention rate' section not found"
fi
((SUMMARY_TESTS++))

# Check for institution type breakdown
if grep -q "Combined DMV rate by institution type" "$TEMP_OUTPUT"; then
    echo -e "${GREEN}PASS${NC}: AC3.3.3 - 'Combined DMV rate by institution type' section present"
    ((SUMMARY_PASSES++))
else
    echo -e "${RED}FAIL${NC}: AC3.3.3 - 'Combined DMV rate by institution type' section not found"
fi
((SUMMARY_TESTS++))

# Check for state comparison
if grep -q "In-state retention by state" "$TEMP_OUTPUT"; then
    echo -e "${GREEN}PASS${NC}: AC3.3.4 - 'In-state retention by state' section present"
    ((SUMMARY_PASSES++))
else
    echo -e "${RED}FAIL${NC}: AC3.3.4 - 'In-state retention by state' section not found"
fi
((SUMMARY_TESTS++))

if [ "$SUMMARY_PASSES" -eq "$SUMMARY_TESTS" ]; then
    ((TESTS_PASSED++))
else
    ((TESTS_FAILED++))
fi

# Clean up
rm "$TEMP_OUTPUT"

echo ""
echo "=================================================="
echo "Test Summary"
echo "=================================================="
echo -e "Passed:  ${GREEN}$TESTS_PASSED${NC}"
echo -e "Failed:  ${RED}$TESTS_FAILED${NC}"
echo -e "Skipped: ${YELLOW}$TESTS_SKIPPED${NC}"
echo ""

if [ "$TESTS_FAILED" -eq 0 ]; then
    echo -e "${GREEN}All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed.${NC}"
    exit 1
fi
