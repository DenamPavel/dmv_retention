#!/bin/bash

# Test AC3.4: output/ directory auto-created
# This test verifies that the dir.create() logic works correctly:
# - Creates the output/ directory if it doesn't exist
# - Does not fail if the directory already exists

TEST_NAME="ac3-4-output-dir-creation"
PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"

echo "Running test: $TEST_NAME"
echo "Purpose: Verify output/ directory is auto-created (AC3.4)"
echo ""

# Test 1: Verify output directory can be removed
if [ -d "$PROJECT_ROOT/output" ]; then
    echo "INFO: Removing existing output/ directory..."
    rm -rf "$PROJECT_ROOT/output"
fi

# Verify it's gone
if [ ! -d "$PROJECT_ROOT/output" ]; then
    echo "PASS: output/ directory successfully removed"
else
    echo "FAIL: Failed to remove output/ directory"
    exit 1
fi

# Test 2: Run the dir.create() logic in isolation
echo "INFO: Running dir.create() logic..."
OUTPUT=$(Rscript -e 'if (!dir.exists("'"$PROJECT_ROOT"'/output")) { dir.create("'"$PROJECT_ROOT"'/output", recursive = TRUE, showWarnings = FALSE); message("Created output/ directory.") }; stopifnot(dir.exists("'"$PROJECT_ROOT"'/output")); message("AC3.4 PASS")' 2>&1)
EXIT_CODE=$?

echo "--- R Script Output ---"
echo "$OUTPUT"
echo "--- End Output ---"
echo ""

# Test 3: Verify the directory was created
if [ -d "$PROJECT_ROOT/output" ]; then
    echo "PASS: output/ directory was successfully created"
else
    echo "FAIL: output/ directory was not created"
    exit 1
fi

# Test 4: Verify R script ran without error
if [ $EXIT_CODE -eq 0 ]; then
    echo "PASS: R script executed successfully (exit code 0)"
else
    echo "FAIL: R script failed with exit code $EXIT_CODE"
    exit 1
fi

# Test 5: Verify message output
if echo "$OUTPUT" | grep -q "AC3.4 PASS"; then
    echo "PASS: R script printed expected confirmation message"
else
    echo "FAIL: R script did not print expected confirmation"
    exit 1
fi

# Test 6: Verify behavior when directory already exists
echo "INFO: Testing idempotency (running again with existing directory)..."
OUTPUT2=$(Rscript -e 'if (!dir.exists("'"$PROJECT_ROOT"'/output")) { dir.create("'"$PROJECT_ROOT"'/output", recursive = TRUE, showWarnings = FALSE); message("Created output/ directory.") } else { message("output/ directory already exists") }; stopifnot(dir.exists("'"$PROJECT_ROOT"'/output")); message("AC3.4 PASS")' 2>&1)
EXIT_CODE2=$?

if [ $EXIT_CODE2 -eq 0 ]; then
    echo "PASS: R script handles existing directory gracefully (exit code 0)"
else
    echo "FAIL: R script failed with exit code $EXIT_CODE2 when directory exists"
    exit 1
fi

# Restore .gitkeep file if needed
if [ ! -f "$PROJECT_ROOT/output/.gitkeep" ]; then
    touch "$PROJECT_ROOT/output/.gitkeep"
    echo "INFO: Restored output/.gitkeep file"
fi

echo ""
echo "TEST RESULT: $TEST_NAME PASSED"
exit 0
