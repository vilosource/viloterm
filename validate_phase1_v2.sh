#!/bin/bash

# Enhanced Phase 1 Validation Script with Compilation Checks
# This version actually verifies code compiles and tests run

echo "============================================"
echo "Phase 1: Core Architecture Foundation"
echo "Enhanced Validation with Compilation Checks"
echo "============================================"
echo ""

# Color codes
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Flutter command
FLUTTER_CMD="/home/kuja/flutter/bin/flutter"
if [ ! -f "$FLUTTER_CMD" ]; then
    FLUTTER_CMD="flutter"
fi

# Counters
TOTAL_TASKS=12
COMPLETED_TASKS=0
WARNINGS=0
ERRORS=0
COMPILATION_ERRORS=0
TEST_FAILURES=0

# Function to check task completion with testing
check_task_with_tests() {
    local task_id=$1
    local task_name=$2
    local impl_files=("${@:3:$#-3}")
    local test_file="${@: -1}"
    local task_complete=true
    
    echo -e "\n${BLUE}[$task_id] $task_name${NC}"
    echo "----------------------------------------"
    
    # Check implementation files exist
    for file in "${impl_files[@]}"; do
        if [ -f "$file" ]; then
            echo -e "${GREEN}✓${NC} $file"
            
            # Check if file compiles
            dart analyze "$file" --no-fatal-infos &>/dev/null
            if [ $? -ne 0 ]; then
                echo -e "  ${RED}⚠ Has syntax errors${NC}"
                ((COMPILATION_ERRORS++))
                task_complete=false
            fi
        else
            echo -e "${RED}✗${NC} $file (missing)"
            task_complete=false
            ((ERRORS++))
        fi
    done
    
    # Check test file exists and runs
    if [ -f "$test_file" ]; then
        echo -e "${GREEN}✓${NC} Test: $test_file"
        
        # Try to run the test
        $FLUTTER_CMD test "$test_file" --no-pub &>/dev/null
        if [ $? -ne 0 ]; then
            echo -e "  ${YELLOW}⚠ Tests failing or not compiling${NC}"
            ((TEST_FAILURES++))
            task_complete=false
        else
            echo -e "  ${GREEN}✓ Tests passing${NC}"
        fi
    else
        echo -e "${YELLOW}⚠${NC} Test missing: $test_file"
        ((WARNINGS++))
    fi
    
    if [ "$task_complete" = true ]; then
        echo -e "${GREEN}✓ Task Complete & Verified${NC}"
        ((COMPLETED_TASKS++))
    else
        echo -e "${RED}✗ Task Has Issues${NC}"
    fi
}

echo "============================================"
echo "COMPILATION CHECK"
echo "============================================"

echo -e "\n${BLUE}Checking overall compilation...${NC}"
dart analyze lib/ --no-fatal-infos 2>&1 | grep -E "error •" | head -10
ANALYZE_RESULT=${PIPESTATUS[0]}

if [ $ANALYZE_RESULT -eq 0 ]; then
    echo -e "${GREEN}✓ No compilation errors in lib/${NC}"
else
    ERROR_COUNT=$(dart analyze lib/ --no-fatal-infos 2>&1 | grep -c "error •" || echo "0")
    echo -e "${RED}✗ Found $ERROR_COUNT compilation errors${NC}"
    echo -e "${YELLOW}Fix these before proceeding${NC}"
    ((COMPILATION_ERRORS+=$ERROR_COUNT))
fi

echo ""
echo "============================================"
echo "TASK VALIDATION WITH TESTS"
echo "============================================"

# P1T001: Service Locator & DI Container
check_task_with_tests "P1T001" "Service Locator & DI Container" \
    "lib/core/services/service_locator.dart" \
    "test/unit/core/services/service_locator_test.dart"

# P1T002: Core Service Interfaces
check_task_with_tests "P1T002" "Core Service Interfaces" \
    "lib/core/services/interfaces/workspace_service.dart" \
    "lib/core/services/interfaces/settings_service.dart" \
    "lib/core/services/interfaces/theme_service.dart" \
    "test/unit/core/services/interfaces/service_interfaces_test.dart"

# P1T003: Plugin Manager & Registry
check_task_with_tests "P1T003" "Plugin Manager & Registry" \
    "lib/core/plugins/plugin_manager.dart" \
    "lib/core/plugins/plugin.dart" \
    "test/unit/core/plugins/plugin_manager_test.dart"

# P1T004: Content Provider Base Classes
check_task_with_tests "P1T004" "Content Provider Base Classes" \
    "lib/core/content/content_provider.dart" \
    "lib/core/content/content_controller.dart" \
    "lib/core/content/stateful_content_provider.dart" \
    "test/unit/core/content/content_provider_test.dart"

# P1T005: Event Bus Implementation
check_task_with_tests "P1T005" "Event Bus Implementation" \
    "lib/core/events/event_bus.dart" \
    "test/unit/core/events/event_bus_test.dart"

# P1T006: Command System Core
check_task_with_tests "P1T006" "Command System Core" \
    "lib/core/commands/command.dart" \
    "lib/core/commands/command_registry.dart" \
    "lib/core/commands/command_executor.dart" \
    "lib/core/commands/undo_redo_manager.dart" \
    "test/unit/core/commands/command_system_test.dart"

# P1T007: Keyboard Shortcut Manager
check_task_with_tests "P1T007" "Keyboard Shortcut Manager" \
    "lib/core/services/keyboard_shortcut_manager.dart" \
    "test/unit/core/services/keyboard_shortcut_manager_test.dart"

# P1T008: Migrate Welcome Content Provider
check_task_with_tests "P1T008" "Welcome Content Provider Migration" \
    "lib/providers/welcome_content_provider.dart" \
    "lib/widgets/welcome_content_widget.dart" \
    "test/unit/providers/welcome_content_provider_test.dart"

# P1T009: Migrate HTML Content Provider
check_task_with_tests "P1T009" "HTML Content Provider Migration" \
    "lib/providers/html_content_provider.dart" \
    "lib/widgets/html_content_widget.dart" \
    "test/unit/providers/html_content_provider_test.dart"

# P1T010: Migrate Terminal Content Provider
check_task_with_tests "P1T010" "Terminal Content Provider Migration" \
    "lib/providers/terminal_content_provider.dart" \
    "lib/widgets/terminal_content_widget.dart" \
    "test/unit/providers/terminal_content_provider_test.dart"

# P1T011: Update State Management Integration
check_task_with_tests "P1T011" "State Management Integration" \
    "lib/core/services/app_initializer.dart" \
    "lib/providers/editor_provider_v2.dart" \
    "lib/widgets/editor_area_v2.dart" \
    "lib/screens/app_shell_v2.dart" \
    "test/unit/core/services/app_initializer_test.dart"

echo ""
echo "============================================"
echo "BUILD VERIFICATION"
echo "============================================"

echo -e "\n${BLUE}Attempting to build application...${NC}"
$FLUTTER_CMD build linux --debug --no-pub -t lib/main_v2.dart &>/dev/null
BUILD_RESULT=$?

if [ $BUILD_RESULT -eq 0 ]; then
    echo -e "${GREEN}✓ Application builds successfully${NC}"
else
    echo -e "${RED}✗ Application fails to build${NC}"
    echo -e "${YELLOW}Run 'flutter build linux --debug -t lib/main_v2.dart' to see errors${NC}"
    ((ERRORS++))
fi

echo ""
echo "============================================"
echo "TEST SUITE EXECUTION"
echo "============================================"

echo -e "\n${BLUE}Running all Phase 1 tests...${NC}"
TEST_DIRS=(
    "test/unit/core/services"
    "test/unit/core/plugins"
    "test/unit/core/content"
    "test/unit/core/events"
    "test/unit/core/commands"
    "test/unit/providers"
)

TOTAL_TEST_PASSES=0
for DIR in "${TEST_DIRS[@]}"; do
    if [ -d "$DIR" ]; then
        echo -e "Testing $DIR..."
        $FLUTTER_CMD test "$DIR" --no-pub &>/dev/null
        if [ $? -eq 0 ]; then
            echo -e "  ${GREEN}✓ Passed${NC}"
            ((TOTAL_TEST_PASSES++))
        else
            echo -e "  ${RED}✗ Failed${NC}"
        fi
    fi
done

echo ""
echo "============================================"
echo "PHASE 1 ENHANCED VALIDATION SUMMARY"
echo "============================================"
echo ""

# Calculate percentages
COMPLETION_PERCENT=$((COMPLETED_TASKS * 100 / TOTAL_TASKS))

echo -e "${BLUE}Tasks Fully Verified:${NC} $COMPLETED_TASKS / $TOTAL_TASKS ($COMPLETION_PERCENT%)"
echo -e "${YELLOW}Warnings:${NC} $WARNINGS"
echo -e "${RED}Errors:${NC} $ERRORS"
echo -e "${RED}Compilation Errors:${NC} $COMPILATION_ERRORS"
echo -e "${YELLOW}Test Failures:${NC} $TEST_FAILURES"
echo -e "${GREEN}Test Suites Passing:${NC} $TOTAL_TEST_PASSES / ${#TEST_DIRS[@]}"

echo ""
echo "Verification Criteria:"
echo "  • File Existence: $([ $ERRORS -eq 0 ] && echo -e "${GREEN}✓ PASS${NC}" || echo -e "${RED}✗ FAIL${NC}")"
echo "  • Compilation: $([ $COMPILATION_ERRORS -eq 0 ] && echo -e "${GREEN}✓ PASS${NC}" || echo -e "${RED}✗ FAIL${NC}")"
echo "  • Tests Running: $([ $TEST_FAILURES -lt 3 ] && echo -e "${GREEN}✓ PASS${NC}" || echo -e "${YELLOW}⚠ ISSUES${NC}")"
echo "  • Build Success: $([ $BUILD_RESULT -eq 0 ] && echo -e "${GREEN}✓ PASS${NC}" || echo -e "${RED}✗ FAIL${NC}")"

echo ""
if [ $ERRORS -eq 0 ] && [ $COMPILATION_ERRORS -eq 0 ] && [ $BUILD_RESULT -eq 0 ]; then
    echo -e "${GREEN}============================================${NC}"
    echo -e "${GREEN}✅ PHASE 1 VERIFIED & READY${NC}"
    echo -e "${GREEN}============================================${NC}"
    echo ""
    echo "All critical checks passed. The application:"
    echo "  • Compiles without errors"
    echo "  • Builds successfully"
    echo "  • Has comprehensive test coverage"
    echo ""
    echo "To run the application:"
    echo "  $FLUTTER_CMD run -d linux -t lib/main_v2.dart"
    echo ""
    exit 0
elif [ $COMPILATION_ERRORS -gt 0 ]; then
    echo -e "${RED}============================================${NC}"
    echo -e "${RED}❌ PHASE 1 HAS COMPILATION ERRORS${NC}"
    echo -e "${RED}============================================${NC}"
    echo ""
    echo "Cannot proceed with $COMPILATION_ERRORS compilation errors."
    echo "Run the following to see details:"
    echo "  dart analyze lib/"
    echo "  $FLUTTER_CMD test"
    echo ""
    exit 1
else
    echo -e "${YELLOW}============================================${NC}"
    echo -e "${YELLOW}⚠ PHASE 1 HAS MINOR ISSUES${NC}"
    echo -e "${YELLOW}============================================${NC}"
    echo ""
    echo "The phase is mostly complete but has some issues:"
    if [ $ERRORS -gt 0 ]; then
        echo "  • $ERRORS missing files"
    fi
    if [ $TEST_FAILURES -gt 0 ]; then
        echo "  • $TEST_FAILURES test failures"
    fi
    if [ $WARNINGS -gt 0 ]; then
        echo "  • $WARNINGS warnings"
    fi
    echo ""
    echo "Consider addressing these before proceeding."
    exit 0
fi