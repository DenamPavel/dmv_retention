#!/bin/bash

# Test AC1.5: Informative error on missing data file
# This test verifies that the script exits with non-zero exit code
# and produces an error message containing "file not found at"
# when given an invalid path to a required data file.

TEST_NAME="ac1-5-missing-data-file"
PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TEST_SCRIPT="${PROJECT_ROOT}/dmv_retention.R"
TEMP_SCRIPT=$(mktemp)
EXIT_CODE=0

echo "Running test: $TEST_NAME"
echo "Purpose: Verify informative error on missing data file (AC1.5)"

# Create a temporary copy of the script with an invalid path
cp "$TEST_SCRIPT" "$TEMP_SCRIPT"

# Replace CONFIG paths with invalid paths
sed -i '' 's|^ICPSR_INST_GEO_PATH.*|ICPSR_INST_GEO_PATH  <- "data/NONEXISTENT_FILE_INST_GEO.dta"|' "$TEMP_SCRIPT"
sed -i '' 's|^ICPSR_CROSSWALK_PATH.*|ICPSR_CROSSWALK_PATH <- "data/NONEXISTENT_FILE_CROSSWALK.dta"|' "$TEMP_SCRIPT"
sed -i '' 's|^ICPSR_INST_META_PATH.*|ICPSR_INST_META_PATH <- "data/NONEXISTENT_FILE_INST_META.dta"|' "$TEMP_SCRIPT"

# Run the script and capture output and exit code
# We cannot use command substitution because it suppresses the exit code
# Instead, write output to a temp file and capture exit code separately
OUTPUT_FILE=$(mktemp)
Rscript "$TEMP_SCRIPT" > "$OUTPUT_FILE" 2>&1
EXIT_CODE=$?
OUTPUT=$(cat "$OUTPUT_FILE")
rm "$OUTPUT_FILE"

# Clean up temp script
rm "$TEMP_SCRIPT"

echo ""
echo "--- Script Output ---"
echo "$OUTPUT"
echo "--- End Output ---"
echo ""

# Test 1: Exit code should be non-zero
if [ $EXIT_CODE -ne 0 ]; then
    echo "PASS: Script exited with non-zero code ($EXIT_CODE)"
else
    echo "FAIL: Script exited with code 0 (expected non-zero)"
    exit 1
fi

# Test 2: Error message should contain "file not found at"
if echo "$OUTPUT" | grep -q "file not found at"; then
    echo "PASS: Error message contains 'file not found at'"
else
    echo "FAIL: Error message does not contain 'file not found at'"
    echo "Expected to find: 'file not found at'"
    exit 1
fi

# Test 3: Error message should contain the file path or label
if echo "$OUTPUT" | grep -q "data/NONEXISTENT_FILE"; then
    echo "PASS: Error message contains the invalid file path"
else
    echo "FAIL: Error message does not contain the invalid file path"
    exit 1
fi

# Test 4: Error message should contain instructions
if echo "$OUTPUT" | grep -q "ICPSR\|README\|download"; then
    echo "PASS: Error message contains helpful instructions"
else
    echo "FAIL: Error message lacks helpful instructions"
    exit 1
fi

echo ""
echo "TEST RESULT: $TEST_NAME PASSED"
exit 0
