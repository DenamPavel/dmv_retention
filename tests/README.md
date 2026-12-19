# DMV Retention - Automated Test Suite

This directory contains automated tests for the DMV Retention project (`dmv_retention.R`).

## Overview

The test suite covers 10 automated-script acceptance criteria (ACs) from the implementation plan:

- **AC1.2**: Rates computed by institution type (3 distinct values)
- **AC1.3**: All 50 states + DC appear in output
- **AC1.4**: Missing home-state geos excluded and warned
- **AC1.5**: Informative error on missing data file
- **AC2.1**: Combined DMV retention rate produced
- **AC2.2**: DMV rate by institution type
- **AC2.3**: Institution-level DMV breakdown CSV
- **AC2.5**: Warning if DMV state has no institutions
- **AC3.1**: state_retention.csv with correct columns
- **AC3.2**: dmv_retention_by_institution.csv with correct columns
- **AC3.3**: Summary table printed to console
- **AC3.4**: output/ directory auto-created

## Test Categories

### Data-Independent Tests
These tests do NOT require ICPSR data files and can run immediately:

- `ac1-5-missing-data-file.sh` - Verifies error handling for missing data files
- `ac3-4-output-dir-creation.sh` - Verifies output directory auto-creation

### Edge-Case Tests (Synthetic Data)
These tests verify warning code paths using synthetic data:

- `ac1-4-home-state-geo-warning.R` - Verifies warning for institutions without home-state geo
- `ac2-5-missing-dmv-state-warning.R` - Verifies warning for missing DMV states

### Data-Dependent Tests
These tests require real ICPSR data files and will skip gracefully if data is missing:

- `data-dependent-tests.sh` - Comprehensive suite covering:
  - AC1.2, AC1.3, AC2.1, AC2.2, AC2.3
  - AC3.1, AC3.2, AC3.3

## Running the Tests

### Run All Tests
```bash
bash tests/run-all-tests.sh
```

This is the recommended way. It runs all tests and handles skipping data-dependent tests gracefully if data is not available.

### Run Individual Test Categories

**Data-independent tests only:**
```bash
bash tests/ac1-5-missing-data-file.sh
bash tests/ac3-4-output-dir-creation.sh
```

**Edge-case tests only:**
```bash
Rscript tests/ac1-4-home-state-geo-warning.R
Rscript tests/ac2-5-missing-dmv-state-warning.R
```

**Data-dependent tests only:**
```bash
bash tests/data-dependent-tests.sh
```

## Expected Behavior

### When ICPSR Data is Missing
Data-dependent tests will print:
```
SKIP: Project Data/ directory not found
These tests require ICPSR data files to be present in: <repo-root>/data
Tests skipped (this is expected if ICPSR data has not been downloaded yet)
```

This is **normal and expected** until you download the ICPSR data.

### When ICPSR Data is Present
Data-dependent tests will run fully and verify:
- Correct CSV columns and headers
- Correct number of states (51)
- Correct number of institution types (3)
- All expected summary sections in console output

## Test Output Interpretation

Each test prints results in format:
```
PASS: [AC ID] - [description]
FAIL: [AC ID] - [description]
SKIP: [AC ID] - [description] (expected when prerequisites missing)
```

Exit codes:
- `0` = Tests passed or skipped gracefully
- `1` = Tests failed

## Implementation Notes

### Data-Independent Tests
These shell scripts test error paths and directory creation without requiring data:

- Mock invalid file paths to trigger error handling
- Verify exit codes and error messages
- Test directory creation/idempotency logic

### Edge-Case Tests
These R scripts test isolated warning code paths:

- Create synthetic data frames matching the script's expected structure
- Exercise the exact warning logic from `dmv_retention.R`
- Verify warning messages have correct format

### Data-Dependent Tests
This shell script wraps the main `dmv_retention.R` and verifies output:

- Skips if `Project Data/` directory does not exist or contains no `.dta` files
- Runs the full script and captures output
- Verifies CSV files, headers, row counts, and console output

## Adding New Tests

To add a new test:

1. Create a new shell script (`.sh`) or R script (`.R`) in this directory
2. Follow the naming convention: `ac[NUMBER]-[brief-description].sh` or `.R`
3. Include a descriptive header comment
4. Print `PASS` or `FAIL` for each assertion
5. Exit with code 0 on success, 1 on failure
6. Update this README
7. Add the test to `run-all-tests.sh`

## Dependencies

- R 4.0+
- `Rscript` executable
- Bash shell
- Standard Unix tools: `grep`, `cut`, `wc`, `head`, `find`
- R packages (auto-loaded by main script): `haven`, `dplyr`

## Notes

- All paths in scripts use absolute paths to ensure consistency
- Tests are designed to be idempotent (safe to run multiple times)
- Data-dependent tests gracefully degrade when data is missing
- Test output uses ANSI color codes for readability
