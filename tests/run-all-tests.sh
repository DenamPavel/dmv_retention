#!/bin/bash

# Master Test Runner
# Runs all automated tests for the DMV Retention project
# Covers both data-independent and data-dependent tests

set -e

PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TESTS_DIR="${PROJECT_ROOT}/tests"

# Colors for output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}DMV Retention - Automated Test Suite${NC}"
echo -e "${BLUE}========================================${NC}"
echo ""

# Track overall results
OVERALL_PASSED=0
OVERALL_FAILED=0
OVERALL_SKIPPED=0

# Test function
run_test() {
    local test_file="$1"
    local test_name="$2"

    echo -e "${BLUE}Running: $test_name${NC}"
    echo "File: $test_file"

    if [ ! -f "$test_file" ]; then
        echo -e "${RED}SKIP${NC}: Test file not found"
        ((OVERALL_SKIPPED++))
        return
    fi

    # Make script executable
    chmod +x "$test_file"

    # Run the test (use Rscript for .R files, bash for .sh files)
    if [[ "$test_file" == *.R ]]; then
        if Rscript "$test_file" 2>&1; then
            echo -e "${GREEN}PASS${NC}: $test_name"
            ((OVERALL_PASSED++))
        else
            echo -e "${RED}FAIL${NC}: $test_name"
            ((OVERALL_FAILED++))
        fi
    else
        if bash "$test_file" 2>&1; then
            echo -e "${GREEN}PASS${NC}: $test_name"
            ((OVERALL_PASSED++))
        else
            echo -e "${RED}FAIL${NC}: $test_name"
            ((OVERALL_FAILED++))
        fi
    fi
    echo ""
}

# Data-independent tests
echo -e "${BLUE}Data-Independent Tests${NC}"
echo "These tests do not require real ICPSR data"
echo "=================================================="
echo ""

run_test "${TESTS_DIR}/ac1-5-missing-data-file.sh" "AC1.5: Missing data file error handling"
run_test "${TESTS_DIR}/ac3-4-output-dir-creation.sh" "AC3.4: Output directory auto-creation"

# Edge-case tests (synthetic data)
echo -e "${BLUE}Edge-Case Tests (Synthetic Data)${NC}"
echo "These tests verify warning code paths in isolation"
echo "=================================================="
echo ""

run_test "${TESTS_DIR}/ac1-4-home-state-geo-warning.R" "AC1.4: Missing home-state geo warning"
run_test "${TESTS_DIR}/ac2-5-missing-dmv-state-warning.R" "AC2.5: Missing DMV state warning"

# Data-dependent tests
echo -e "${BLUE}Data-Dependent Tests${NC}"
echo "These tests require real ICPSR data and will skip gracefully if data is missing"
echo "=================================================="
echo ""

run_test "${TESTS_DIR}/data-dependent-tests.sh" "Data-dependent test suite (AC1.2, AC1.3, AC2.1, AC2.2, AC2.3, AC3.1, AC3.2, AC3.3)"

# Summary
echo ""
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}Test Summary${NC}"
echo -e "${BLUE}========================================${NC}"
echo -e "Passed:  ${GREEN}${OVERALL_PASSED}${NC}"
echo -e "Failed:  ${RED}${OVERALL_FAILED}${NC}"
echo -e "Skipped: ${YELLOW}${OVERALL_SKIPPED}${NC}"
echo ""

if [ "$OVERALL_FAILED" -eq 0 ]; then
    echo -e "${GREEN}All tests passed or skipped gracefully!${NC}"
    echo ""
    echo "Notes:"
    echo "  - Data-dependent tests skipped because ICPSR data is not available"
    echo "  - This is expected behavior until data files are downloaded"
    echo "  - Once data is available in Project Data/, data-dependent tests will run"
    echo ""
    exit 0
else
    echo -e "${RED}Some tests failed. See output above for details.${NC}"
    echo ""
    exit 1
fi
