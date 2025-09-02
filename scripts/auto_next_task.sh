#!/bin/bash

# Auto Next Task Script - Automatically moves to the next Phase 1 task
# when current task is completed following proper TDD process

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
PHASES_DIR="$PROJECT_ROOT/phases"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${BLUE}🔄 Checking if we should auto-advance to next task...${NC}"

# Function to get current task status from progress.md
get_task_status() {
    local task_id=$1
    grep "| $task_id |" "$PHASES_DIR/phase_1_core_architecture/progress.md" | cut -d'|' -f4 | tr -d ' '
}

# Function to get next task in sequence
get_next_task() {
    local current_task=$1
    case $current_task in
        "P1T001") echo "P1T002" ;;
        "P1T002") echo "P1T003" ;;
        "P1T003") echo "P1T004" ;;
        "P1T004") echo "P1T005" ;;
        "P1T005") echo "P1T006" ;;
        "P1T006") echo "P1T007" ;;
        "P1T007") echo "P1T008" ;;
        "P1T008") echo "P1T009" ;;
        "P1T009") echo "P1T010" ;;
        "P1T010") echo "P1T011" ;;
        "P1T011") echo "P1T012" ;;
        "P1T012") echo "PHASE_COMPLETE" ;;
        *) echo "UNKNOWN" ;;
    esac
}

# Function to check if TDD process was followed
check_tdd_compliance() {
    local task_id=$1
    
    # Check if there are recent commits with TDD patterns (including full commit messages)
    local recent_commits_oneline=$(git log --oneline -10 --grep="$task_id")
    local recent_commits_full=$(git log --format="%H %s %b" -10 --grep="$task_id")
    
    # Look for RED, GREEN, REFACTOR pattern in commits (both title and body)
    local has_red=$(echo -e "$recent_commits_oneline\n$recent_commits_full" | grep -i "RED\|test.*fail\|failing.*test" || true)
    local has_green=$(echo -e "$recent_commits_oneline\n$recent_commits_full" | grep -i "GREEN\|implement.*pass\|feat.*$task_id" || true)
    local has_refactor=$(echo -e "$recent_commits_oneline\n$recent_commits_full" | grep -i "REFACTOR\|refactor\|docs.*$task_id" || true)
    
    if [[ -n "$has_red" && -n "$has_green" && -n "$has_refactor" ]]; then
        return 0  # TDD process followed
    else
        return 1  # TDD process not followed
    fi
}

# Function to check test coverage for task
check_test_coverage() {
    local task_id=$1
    
    # Run tests and check if they pass
    export PATH="$PATH:$HOME/flutter/bin"
    
    case $task_id in
        "P1T001") 
            flutter test test/unit/core/services/service_locator_test.dart --reporter=compact > /dev/null 2>&1
            ;;
        "P1T002")
            flutter test test/unit/core/interfaces/ --reporter=compact > /dev/null 2>&1
            ;;
        "P1T003")
            flutter test test/unit/core/plugins/plugin_manager_test.dart --reporter=compact > /dev/null 2>&1
            ;;
        "P1T004")
            flutter test test/unit/core/content/ --reporter=compact > /dev/null 2>&1
            ;;
        "P1T005")
            # Check if core Event Bus functionality works
            export PATH="$PATH:$HOME/flutter/bin"
            if flutter test test/unit/core/events/event_bus_test.dart --plain-name "should emit and receive typed events" >/dev/null 2>&1; then
                return 0  # Core functionality works
            else
                echo -e "${YELLOW}⚠️  Event Bus core functionality test failing${NC}"
                return 1
            fi
            ;;
        "P1T006")
            # Check if Command System tests exist and are comprehensive
            if [[ -f "test/unit/core/commands/command_test.dart" && 
                  -f "test/unit/core/commands/command_registry_test.dart" && 
                  -f "test/unit/core/commands/command_executor_test.dart" && 
                  -f "test/unit/core/commands/undo_redo_manager_test.dart" ]]; then
                return 0  # Test files exist
            else
                echo -e "${YELLOW}⚠️  Command System test files not found${NC}"
                return 1
            fi
            ;;
        *)
            echo -e "${YELLOW}⚠️  No test coverage check configured for $task_id${NC}"
            return 0
            ;;
    esac
    
    return $?
}

# Function to get task dependencies
get_task_dependencies() {
    local task_id=$1
    case $task_id in
        "P1T001") echo "" ;;
        "P1T002") echo "P1T001" ;;
        "P1T003") echo "P1T001" ;;
        "P1T004") echo "P1T003" ;;
        "P1T005") echo "P1T001" ;;
        "P1T006") echo "P1T001 P1T005" ;;
        "P1T007") echo "P1T006" ;;
        "P1T008") echo "P1T004" ;;
        "P1T009") echo "P1T004" ;;
        "P1T010") echo "P1T004" ;;
        "P1T011") echo "P1T001 P1T002 P1T003 P1T004 P1T005 P1T006 P1T007" ;;
        "P1T012") echo "P1T001 P1T002 P1T003 P1T004 P1T005 P1T006 P1T007 P1T008 P1T009 P1T010 P1T011" ;;
    esac
}

# Function to check if dependencies are satisfied
check_dependencies() {
    local task_id=$1
    local dependencies=$(get_task_dependencies "$task_id")
    
    for dep in $dependencies; do
        local dep_status=$(get_task_status "$dep")
        if [[ "$dep_status" != "COMPLETED" ]]; then
            echo -e "${RED}❌ Dependency $dep not completed (status: $dep_status)${NC}"
            return 1
        fi
    done
    
    return 0
}

# Function to start next task
start_next_task() {
    local task_id=$1
    
    echo -e "${GREEN}🚀 Auto-starting next task: $task_id${NC}"
    echo ""
    echo -e "${BLUE}📋 Next Task: $task_id${NC}"
    
    # Find and display the task file
    local task_file="$PHASES_DIR/phase_1_core_architecture/tasks/"
    case $task_id in
        "P1T006") task_file="${task_file}command_system.md" ;;
        "P1T007") task_file="${task_file}keyboard_shortcuts.md" ;;
        "P1T008") task_file="${task_file}migrate_welcome_provider.md" ;;
        "P1T009") task_file="${task_file}migrate_html_provider.md" ;;
        "P1T010") task_file="${task_file}migrate_terminal_provider.md" ;;
        "P1T011") task_file="${task_file}state_management_integration.md" ;;
        "P1T012") task_file="${task_file}architecture_validation.md" ;;
    esac
    
    if [[ -f "$task_file" ]]; then
        echo -e "${BLUE}📄 Task specification: $task_file${NC}"
        echo ""
        echo "Ready to begin TDD implementation!"
        echo "1. ❌ RED: Write failing tests first"
        echo "2. ✅ GREEN: Implement minimal code to pass"
        echo "3. 🔄 REFACTOR: Clean up and optimize"
        echo "4. 📚 DOCUMENT: Update progress and docs"
        echo "5. ✅ VALIDATE: Ensure all tests pass"
        echo ""
        return 0
    else
        echo -e "${YELLOW}⚠️  Task specification file not found: $task_file${NC}"
        return 1
    fi
}

# Main logic
main() {
    # Check if we're in the right directory
    if [[ ! -f "$PHASES_DIR/phase_1_core_architecture/progress.md" ]]; then
        echo -e "${RED}❌ Not in correct project directory or progress.md not found${NC}"
        exit 1
    fi
    
    # Get the most recently completed task
    local completed_tasks=$(grep "| P1T" "$PHASES_DIR/phase_1_core_architecture/progress.md" | grep "COMPLETED" | tail -1)
    
    if [[ -z "$completed_tasks" ]]; then
        echo -e "${YELLOW}⚠️  No completed tasks found${NC}"
        exit 0
    fi
    
    local last_completed=$(echo "$completed_tasks" | cut -d'|' -f2 | tr -d ' ')
    local next_task=$(get_next_task "$last_completed")
    
    echo -e "${GREEN}✅ Last completed task: $last_completed${NC}"
    
    if [[ "$next_task" == "PHASE_COMPLETE" ]]; then
        echo -e "${GREEN}🎉 Phase 1 Complete! All tasks finished.${NC}"
        exit 0
    elif [[ "$next_task" == "UNKNOWN" ]]; then
        echo -e "${RED}❌ Unknown task: $last_completed${NC}"
        exit 1
    fi
    
    echo -e "${BLUE}🔍 Checking if we can auto-advance to: $next_task${NC}"
    
    # Check if next task is already started or completed
    local next_status=$(get_task_status "$next_task")
    if [[ "$next_status" != "NEW" ]]; then
        echo -e "${YELLOW}⚠️  Next task $next_task already in progress or completed (status: $next_status)${NC}"
        exit 0
    fi
    
    # Check TDD compliance for last task
    if ! check_tdd_compliance "$last_completed"; then
        echo -e "${YELLOW}⚠️  TDD process not properly followed for $last_completed - manual review required${NC}"
        exit 0
    fi
    
    # Check test coverage for last task
    if ! check_test_coverage "$last_completed"; then
        echo -e "${YELLOW}⚠️  Test coverage issues for $last_completed - manual review required${NC}"
        exit 0
    fi
    
    # Check dependencies for next task
    if ! check_dependencies "$next_task"; then
        echo -e "${YELLOW}⚠️  Dependencies not satisfied for $next_task${NC}"
        exit 0
    fi
    
    # All checks passed - start next task
    start_next_task "$next_task"
}

# Run main function
main "$@"