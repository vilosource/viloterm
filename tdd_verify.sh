#!/bin/bash

# TDD Verification Script
# Ensures tests and implementation are correctly implemented before marking tasks complete

set -e  # Exit on any error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check if Flutter is available
FLUTTER_CMD="/home/kuja/flutter/bin/flutter"
if [ ! -f "$FLUTTER_CMD" ]; then
    FLUTTER_CMD="flutter"
fi

# Arguments
TASK_ID=$1
TEST_PATH=$2
IMPL_PATH=$3

if [ -z "$TASK_ID" ] || [ -z "$TEST_PATH" ] || [ -z "$IMPL_PATH" ]; then
    echo -e "${RED}Usage: $0 <task_id> <test_path> <implementation_path>${NC}"
    exit 1
fi

echo -e "${BLUE}=== TDD Verification for $TASK_ID ===${NC}"
echo ""

# Step 1: Verify files exist
echo -e "${YELLOW}Step 1: Checking file existence...${NC}"
if [ ! -f "$TEST_PATH" ]; then
    echo -e "${RED}❌ Test file does not exist: $TEST_PATH${NC}"
    exit 1
fi
if [ ! -f "$IMPL_PATH" ]; then
    echo -e "${RED}❌ Implementation file does not exist: $IMPL_PATH${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Both files exist${NC}"
echo ""

# Step 2: Verify implementation compiles
echo -e "${YELLOW}Step 2: Checking implementation syntax...${NC}"
dart analyze "$IMPL_PATH" --no-fatal-infos 2>&1 | tee /tmp/dart_analyze.log
if [ ${PIPESTATUS[0]} -ne 0 ]; then
    echo -e "${RED}❌ Implementation has syntax errors${NC}"
    echo -e "${RED}Fix these errors before proceeding${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Implementation syntax is valid${NC}"
echo ""

# Step 3: Verify test compiles
echo -e "${YELLOW}Step 3: Checking test compilation...${NC}"
dart analyze "$TEST_PATH" --no-fatal-infos 2>&1 | tee /tmp/test_analyze.log
if [ ${PIPESTATUS[0]} -ne 0 ]; then
    echo -e "${RED}❌ Test does not compile${NC}"
    echo -e "${RED}Fix test compilation errors before proceeding${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Test compiles successfully${NC}"
echo ""

# Step 4: Run the test
echo -e "${YELLOW}Step 4: Running test...${NC}"
$FLUTTER_CMD test "$TEST_PATH" --no-pub 2>&1 | tee /tmp/test_run.log
TEST_RESULT=${PIPESTATUS[0]}

if [ $TEST_RESULT -ne 0 ]; then
    echo -e "${RED}❌ Tests are failing${NC}"
    echo -e "${YELLOW}Review test output above and fix issues${NC}"
    exit 1
fi
echo -e "${GREEN}✓ All tests pass${NC}"
echo ""

# Step 5: Check for TODO or FIXME comments
echo -e "${YELLOW}Step 5: Checking for incomplete work...${NC}"
TODO_COUNT=$(grep -c "TODO\|FIXME\|XXX" "$IMPL_PATH" 2>/dev/null || true)
if [ "$TODO_COUNT" -gt 0 ]; then
    echo -e "${YELLOW}⚠ Found $TODO_COUNT TODO/FIXME comments in implementation${NC}"
    grep -n "TODO\|FIXME\|XXX" "$IMPL_PATH" || true
fi

# Step 6: Basic test coverage check
echo -e "${YELLOW}Step 6: Checking test coverage...${NC}"
TEST_COUNT=$(grep -c "test(" "$TEST_PATH" 2>/dev/null || true)
if [ "$TEST_COUNT" -lt 3 ]; then
    echo -e "${YELLOW}⚠ Only $TEST_COUNT tests found. Consider adding more test cases${NC}"
else
    echo -e "${GREEN}✓ Found $TEST_COUNT test cases${NC}"
fi
echo ""

# Summary
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}✅ TDD Verification PASSED for $TASK_ID${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo "Summary:"
echo "  • Implementation syntax: Valid"
echo "  • Test compilation: Success"
echo "  • Test execution: All pass"
echo "  • Test count: $TEST_COUNT"
if [ "$TODO_COUNT" -gt 0 ]; then
    echo "  • Pending items: $TODO_COUNT TODO/FIXME comments"
fi
echo ""
echo -e "${BLUE}Task $TASK_ID is ready to be marked complete${NC}"

exit 0