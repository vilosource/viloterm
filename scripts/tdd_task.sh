#!/bin/bash

# TDD Task Helper Script
# Usage: ./scripts/tdd_task.sh P1T004 "Content Provider Base Classes"

TASK_ID=$1
TASK_NAME=$2

if [ -z "$TASK_ID" ] || [ -z "$TASK_NAME" ]; then
    echo "Usage: $0 <TASK_ID> <TASK_NAME>"
    echo "Example: $0 P1T004 'Content Provider Base Classes'"
    exit 1
fi

echo "========================================="
echo "Starting TDD Workflow for $TASK_ID: $TASK_NAME"
echo "========================================="

# Function to run tests and check result
run_tests() {
    local test_path=$1
    local expected_result=$2
    
    echo "Running tests..."
    if flutter test $test_path; then
        if [ "$expected_result" = "fail" ]; then
            echo "❌ ERROR: Tests should be FAILING but they PASSED!"
            echo "⚠️  You may have written implementation before tests!"
            return 1
        else
            echo "✅ Tests PASSING as expected"
            return 0
        fi
    else
        if [ "$expected_result" = "fail" ]; then
            echo "✅ Tests FAILING as expected (RED phase)"
            return 0
        else
            echo "❌ Tests FAILING but should be PASSING!"
            return 1
        fi
    fi
}

# Phase tracking
PHASE_FILE=".claude/current_phase_$TASK_ID.txt"
mkdir -p .claude

# Get current phase
if [ -f "$PHASE_FILE" ]; then
    CURRENT_PHASE=$(cat $PHASE_FILE)
else
    CURRENT_PHASE="RED"
fi

case $CURRENT_PHASE in
    "RED")
        echo "📝 Phase 1: RED - Write failing tests"
        echo "Next steps:"
        echo "1. Create test file for $TASK_NAME"
        echo "2. Write comprehensive tests"
        echo "3. Run: $0 $TASK_ID '$TASK_NAME' to verify tests fail"
        echo ""
        echo "Have you written your tests? (y/n)"
        read -r response
        if [ "$response" = "y" ]; then
            echo "Enter test file path (e.g., test/unit/core/...):"
            read -r TEST_PATH
            run_tests $TEST_PATH "fail"
            if [ $? -eq 0 ]; then
                echo "GREEN" > $PHASE_FILE
                echo "✅ RED phase complete! Moving to GREEN phase."
                echo "Now implement code to make tests pass."
            fi
        fi
        ;;
        
    "GREEN")
        echo "💚 Phase 2: GREEN - Make tests pass"
        echo "Implement the minimum code needed to pass all tests"
        echo ""
        echo "Have you implemented the code? (y/n)"
        read -r response
        if [ "$response" = "y" ]; then
            echo "Enter test file path:"
            read -r TEST_PATH
            run_tests $TEST_PATH "pass"
            if [ $? -eq 0 ]; then
                echo "REFACTOR" > $PHASE_FILE
                echo "✅ GREEN phase complete! Moving to REFACTOR phase."
                
                # Count tests
                echo "How many tests are passing?"
                read -r TEST_COUNT
                echo $TEST_COUNT > ".claude/test_count_$TASK_ID.txt"
            fi
        fi
        ;;
        
    "REFACTOR")
        echo "🔧 Phase 3: REFACTOR - Improve code quality"
        echo "Clean up implementation while keeping tests green"
        echo ""
        echo "Run flutter analyze..."
        flutter analyze
        echo ""
        echo "Is refactoring complete? (y/n)"
        read -r response
        if [ "$response" = "y" ]; then
            echo "DOCUMENT" > $PHASE_FILE
            echo "✅ REFACTOR phase complete! Moving to DOCUMENT phase."
        fi
        ;;
        
    "DOCUMENT")
        echo "📚 Phase 4: DOCUMENT - Update tracking"
        echo "Update these files:"
        echo "1. /phases/IMPLEMENTATION_STATUS.md"
        echo "2. /phases/phase_1_core_architecture/progress.md"
        echo "3. /phases/phase_1_core_architecture/tasks/[task].md"
        echo ""
        echo "Documentation updated? (y/n)"
        read -r response
        if [ "$response" = "y" ]; then
            echo "VALIDATE" > $PHASE_FILE
            echo "✅ DOCUMENT phase complete! Moving to VALIDATE phase."
        fi
        ;;
        
    "VALIDATE")
        echo "✔️ Phase 5: VALIDATE - Final checks"
        echo "Running full test suite..."
        flutter test
        if [ $? -eq 0 ]; then
            echo ""
            echo "🎉 Task $TASK_ID COMPLETE!"
            echo "All phases successfully completed."
            rm -f $PHASE_FILE
            rm -f ".claude/test_count_$TASK_ID.txt"
            
            echo ""
            echo "🔄 Checking for automatic next task progression..."
            
            # Try to auto-advance to next task
            if [[ -x "$SCRIPT_DIR/auto_next_task.sh" ]]; then
                "$SCRIPT_DIR/auto_next_task.sh"
            else
                echo "⚠️  Auto next task script not found - manual task selection required"
            fi
        else
            echo "❌ Validation failed! Fix issues and try again."
        fi
        ;;
esac

echo ""
echo "Current phase: $CURRENT_PHASE"
echo "Run this script again to continue workflow."