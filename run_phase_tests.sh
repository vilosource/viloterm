#!/bin/bash

# Phase Test Runner
# Runs all tests for a phase and provides detailed reporting

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Flutter command
FLUTTER_CMD="/home/kuja/flutter/bin/flutter"
if [ ! -f "$FLUTTER_CMD" ]; then
    FLUTTER_CMD="flutter"
fi

PHASE=$1
if [ -z "$PHASE" ]; then
    echo -e "${RED}Usage: $0 <phase_number>${NC}"
    echo "Example: $0 1"
    exit 1
fi

echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}Phase $PHASE Test Suite${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""

# Step 1: Run dart analyzer on all lib files
echo -e "${YELLOW}Step 1: Static Analysis${NC}"
echo "----------------------------------------"
dart analyze lib/ --no-fatal-infos 2>&1 | tee /tmp/phase_analyze.log
ANALYZE_RESULT=${PIPESTATUS[0]}

if [ $ANALYZE_RESULT -ne 0 ]; then
    echo -e "${RED}❌ Static analysis failed${NC}"
    echo -e "${RED}Fix syntax errors before running tests${NC}"
    
    # Count errors
    ERROR_COUNT=$(grep -c "error •" /tmp/phase_analyze.log 2>/dev/null || echo "0")
    WARNING_COUNT=$(grep -c "warning •" /tmp/phase_analyze.log 2>/dev/null || echo "0")
    INFO_COUNT=$(grep -c "info •" /tmp/phase_analyze.log 2>/dev/null || echo "0")
    
    echo ""
    echo "Analysis Summary:"
    echo "  • Errors: $ERROR_COUNT"
    echo "  • Warnings: $WARNING_COUNT"
    echo "  • Info: $INFO_COUNT"
    echo ""
    echo -e "${YELLOW}Run 'dart analyze lib/' to see details${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Static analysis passed${NC}"
echo ""

# Step 2: Check if app builds
echo -e "${YELLOW}Step 2: Build Check${NC}"
echo "----------------------------------------"
echo "Checking if application compiles..."
$FLUTTER_CMD build linux --debug --no-pub 2>&1 | grep -E "ERROR:|Building Linux|Build process failed" | head -20
BUILD_RESULT=${PIPESTATUS[0]}

if [ $BUILD_RESULT -ne 0 ]; then
    echo -e "${RED}❌ Application does not compile${NC}"
    echo -e "${YELLOW}Fix compilation errors before running tests${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Application builds successfully${NC}"
echo ""

# Step 3: Run all unit tests
echo -e "${YELLOW}Step 3: Unit Tests${NC}"
echo "----------------------------------------"

# Find all test files for this phase
if [ "$PHASE" = "1" ]; then
    TEST_DIRS=(
        "test/unit/core/services"
        "test/unit/core/plugins"
        "test/unit/core/content"
        "test/unit/core/events"
        "test/unit/core/commands"
        "test/unit/providers"
    )
else
    TEST_DIRS=("test/unit")
fi

TOTAL_TESTS=0
PASSED_TESTS=0
FAILED_TESTS=0
SKIPPED_TESTS=0

for DIR in "${TEST_DIRS[@]}"; do
    if [ -d "$DIR" ]; then
        echo -e "${BLUE}Testing $DIR...${NC}"
        
        # Count test files
        TEST_FILES=$(find "$DIR" -name "*_test.dart" 2>/dev/null | wc -l)
        echo "Found $TEST_FILES test files"
        
        if [ "$TEST_FILES" -gt 0 ]; then
            # Run tests and capture output
            $FLUTTER_CMD test "$DIR" --no-pub 2>&1 | tee /tmp/test_output.log
            TEST_RESULT=${PIPESTATUS[0]}
            
            # Parse results
            if grep -q "All tests passed!" /tmp/test_output.log; then
                TESTS_IN_DIR=$(grep -oP '\d+(?= tests? passed)' /tmp/test_output.log | tail -1 || echo "0")
                PASSED_TESTS=$((PASSED_TESTS + TESTS_IN_DIR))
                echo -e "${GREEN}✓ All tests in $DIR passed ($TESTS_IN_DIR tests)${NC}"
            else
                echo -e "${RED}✗ Some tests in $DIR failed${NC}"
                FAILED_TESTS=$((FAILED_TESTS + 1))
            fi
        fi
        echo ""
    fi
done

# Step 4: Test Coverage Report
echo -e "${YELLOW}Step 4: Test Coverage${NC}"
echo "----------------------------------------"

# Count total test files
TOTAL_TEST_FILES=$(find test -name "*_test.dart" 2>/dev/null | wc -l)
TOTAL_LIB_FILES=$(find lib -name "*.dart" 2>/dev/null | wc -l)

echo "Test Statistics:"
echo "  • Test files: $TOTAL_TEST_FILES"
echo "  • Library files: $TOTAL_LIB_FILES"
echo "  • Test/Code ratio: $(echo "scale=2; $TOTAL_TEST_FILES / $TOTAL_LIB_FILES" | bc)%"
echo ""

# Step 5: Check for missing tests
echo -e "${YELLOW}Step 5: Missing Test Check${NC}"
echo "----------------------------------------"

# Find lib files without corresponding tests
MISSING_TESTS=0
for LIB_FILE in $(find lib -name "*.dart" -not -path "*/generated/*" 2>/dev/null); do
    # Convert lib path to test path
    TEST_FILE=$(echo "$LIB_FILE" | sed 's|^lib/|test/unit/|' | sed 's|\.dart$|_test.dart|')
    
    if [ ! -f "$TEST_FILE" ]; then
        if [ $MISSING_TESTS -eq 0 ]; then
            echo -e "${YELLOW}Files without tests:${NC}"
        fi
        echo "  • $LIB_FILE"
        MISSING_TESTS=$((MISSING_TESTS + 1))
    fi
done

if [ $MISSING_TESTS -eq 0 ]; then
    echo -e "${GREEN}✓ All files have corresponding tests${NC}"
else
    echo -e "${YELLOW}⚠ $MISSING_TESTS files lack tests${NC}"
fi
echo ""

# Final Summary
echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}PHASE $PHASE TEST SUMMARY${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""

CHECKS_PASSED=0
TOTAL_CHECKS=5

echo "Verification Results:"
if [ $ANALYZE_RESULT -eq 0 ]; then
    echo -e "  ${GREEN}✓${NC} Static Analysis: PASSED"
    CHECKS_PASSED=$((CHECKS_PASSED + 1))
else
    echo -e "  ${RED}✗${NC} Static Analysis: FAILED"
fi

if [ $BUILD_RESULT -eq 0 ]; then
    echo -e "  ${GREEN}✓${NC} Build Check: PASSED"
    CHECKS_PASSED=$((CHECKS_PASSED + 1))
else
    echo -e "  ${RED}✗${NC} Build Check: FAILED"
fi

if [ $FAILED_TESTS -eq 0 ]; then
    echo -e "  ${GREEN}✓${NC} Unit Tests: ALL PASSED"
    CHECKS_PASSED=$((CHECKS_PASSED + 1))
else
    echo -e "  ${RED}✗${NC} Unit Tests: SOME FAILED"
fi

if [ $TOTAL_TEST_FILES -gt 20 ]; then
    echo -e "  ${GREEN}✓${NC} Test Coverage: ADEQUATE ($TOTAL_TEST_FILES test files)"
    CHECKS_PASSED=$((CHECKS_PASSED + 1))
else
    echo -e "  ${YELLOW}⚠${NC} Test Coverage: LOW ($TOTAL_TEST_FILES test files)"
fi

if [ $MISSING_TESTS -lt 5 ]; then
    echo -e "  ${GREEN}✓${NC} Missing Tests: ACCEPTABLE ($MISSING_TESTS files)"
    CHECKS_PASSED=$((CHECKS_PASSED + 1))
else
    echo -e "  ${YELLOW}⚠${NC} Missing Tests: HIGH ($MISSING_TESTS files)"
fi

echo ""
echo "Overall: $CHECKS_PASSED/$TOTAL_CHECKS checks passed"
echo ""

if [ $CHECKS_PASSED -eq $TOTAL_CHECKS ]; then
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}🎉 PHASE $PHASE FULLY VERIFIED!${NC}"
    echo -e "${GREEN}========================================${NC}"
    exit 0
elif [ $CHECKS_PASSED -ge 3 ]; then
    echo -e "${YELLOW}========================================${NC}"
    echo -e "${YELLOW}⚠ PHASE $PHASE PARTIALLY VERIFIED${NC}"
    echo -e "${YELLOW}========================================${NC}"
    echo -e "${YELLOW}Review warnings above before proceeding${NC}"
    exit 0
else
    echo -e "${RED}========================================${NC}"
    echo -e "${RED}❌ PHASE $PHASE VERIFICATION FAILED${NC}"
    echo -e "${RED}========================================${NC}"
    echo -e "${RED}Fix critical issues before continuing${NC}"
    exit 1
fi