# Automated TDD Development Workflow System

## Overview

This document describes a comprehensive, automated development workflow system that enforces Test-Driven Development (TDD) methodology and automatically progresses through project tasks. The system combines rigorous TDD practices with intelligent automation to ensure consistent, high-quality development while minimizing manual overhead.

## Table of Contents

1. [Core Philosophy](#core-philosophy)
2. [Workflow Components](#workflow-components)
3. [Setup Instructions](#setup-instructions)
4. [TDD Enforcement System](#tdd-enforcement-system)
5. [Automated Task Progression](#automated-task-progression)
6. [Project Structure](#project-structure)
7. [Scripts and Automation](#scripts-and-automation)
8. [Quality Assurance](#quality-assurance)
9. [Usage Examples](#usage-examples)
10. [Troubleshooting](#troubleshooting)

## Core Philosophy

### Principles

1. **Test-First Development**: All implementation follows strict RED-GREEN-REFACTOR-DOCUMENT-VALIDATE cycles
2. **Automation Over Manual**: Eliminate manual task transitions and process compliance checking
3. **Quality Gates**: Multiple validation layers ensure code quality and architectural integrity
4. **Incremental Progress**: Small, measurable tasks with clear success criteria
5. **Self-Documenting Process**: Progress tracking and documentation are automated

### Benefits

- **Consistency**: Enforced TDD methodology across all development
- **Quality**: High test coverage (>90%) and rigorous validation
- **Productivity**: Automated task progression eliminates context switching overhead
- **Traceability**: Complete audit trail of development process
- **Maintainability**: Well-tested, documented codebase with clear architecture

## Workflow Components

### 1. Phase-Based Task Management

```
Project
├── phases/
│   ├── IMPLEMENTATION_STATUS.md     # Live project dashboard
│   ├── README.md                    # Phase management guide
│   └── phase_1_core_architecture/
│       ├── phase_1_overview.md      # Phase objectives
│       ├── progress.md              # Detailed progress tracking
│       └── tasks/
│           ├── service_locator.md   # P1T001 specification
│           ├── event_bus.md         # P1T005 specification
│           └── ...                  # Other task specifications
```

**Key Features:**
- Hierarchical task organization (Phases → Tasks → Subtasks)
- Dependency tracking and validation
- Real-time progress monitoring
- Automated status updates

### 2. TDD Enforcement System

**Five-Phase TDD Cycle:**

1. **🔴 RED Phase**: Write failing tests first
2. **🟢 GREEN Phase**: Implement minimal code to pass tests
3. **🔄 REFACTOR Phase**: Clean up and optimize implementation
4. **📚 DOCUMENT Phase**: Update documentation and progress tracking
5. **✅ VALIDATE Phase**: Run full test suite and quality checks

### 3. Automated Task Progression

**Smart Advancement Logic:**
- Detects task completion through commit patterns and status updates
- Validates TDD compliance before auto-advancing
- Checks dependency satisfaction
- Presents next task specification automatically

## Setup Instructions

### Prerequisites

- Git repository
- Flutter/Dart development environment (adapt for other languages)
- Bash shell environment

### Step 1: Create Project Structure

```bash
# Create phase management structure
mkdir -p phases/phase_1_core_architecture/tasks
mkdir -p scripts
mkdir -p docs/development
mkdir -p test/unit
mkdir -p .claude

# Create documentation files
touch phases/IMPLEMENTATION_STATUS.md
touch phases/README.md
touch phases/phase_1_core_architecture/phase_1_overview.md
touch phases/phase_1_core_architecture/progress.md
```

### Step 2: Set Up Scripts Directory

Create the following scripts in the `scripts/` directory:

#### A. TDD Workflow Script (`scripts/tdd_task.sh`)

```bash
#!/bin/bash

# TDD Workflow Enforcement Script
# Guides through RED-GREEN-REFACTOR-DOCUMENT-VALIDATE cycle

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Task ID parameter (e.g., P1T001)
TASK_ID=${1:-""}

if [[ -z "$TASK_ID" ]]; then
    echo "Usage: $0 <TASK_ID>"
    echo "Example: $0 P1T001"
    exit 1
fi

# Phase tracking file
PHASE_FILE=".claude/current_phase_$TASK_ID.txt"

# Determine current phase
if [[ -f "$PHASE_FILE" ]]; then
    CURRENT_PHASE=$(cat "$PHASE_FILE")
else
    CURRENT_PHASE="RED"
    echo "RED" > "$PHASE_FILE"
fi

echo -e "${BLUE}🔄 TDD Workflow for Task: $TASK_ID${NC}"
echo -e "${BLUE}Current Phase: $CURRENT_PHASE${NC}"
echo ""

case $CURRENT_PHASE in
    "RED")
        echo -e "${RED}🔴 Phase 1: RED - Write Failing Tests${NC}"
        echo "Write comprehensive failing tests for $TASK_ID"
        echo "Tests should cover all requirements and edge cases"
        echo ""
        echo "When tests are written and failing:"
        echo "  git add -A && git commit -m 'test($TASK_ID): Add failing tests - RED phase'"
        echo "  echo 'GREEN' > $PHASE_FILE"
        echo ""
        echo "✋ Important: All tests must FAIL before proceeding to GREEN phase"
        ;;
        
    "GREEN")
        echo -e "${GREEN}🟢 Phase 2: GREEN - Minimal Implementation${NC}"
        echo "Implement minimal code to make tests pass for $TASK_ID"
        echo "Focus on making tests pass, not perfect code"
        echo ""
        echo "When tests pass:"
        echo "  git add -A && git commit -m 'feat($TASK_ID): Implement core functionality - GREEN phase'"
        echo "  echo 'REFACTOR' > $PHASE_FILE"
        ;;
        
    "REFACTOR")
        echo -e "${YELLOW}🔄 Phase 3: REFACTOR - Clean & Optimize${NC}"
        echo "Refactor and optimize implementation for $TASK_ID"
        echo "Improve code quality while maintaining test coverage"
        echo ""
        echo "When refactoring complete:"
        echo "  git add -A && git commit -m 'refactor($TASK_ID): Clean up implementation - REFACTOR phase'"
        echo "  echo 'DOCUMENT' > $PHASE_FILE"
        ;;
        
    "DOCUMENT")
        echo -e "${BLUE}📚 Phase 4: DOCUMENT - Update Progress${NC}"
        echo "Update documentation and progress tracking for $TASK_ID"
        echo "- Update task status to COMPLETED"
        echo "- Update progress.md with actual hours and test counts"
        echo "- Update IMPLEMENTATION_STATUS.md"
        echo ""
        echo "When documentation complete:"
        echo "  git add -A && git commit -m 'docs($TASK_ID): Update documentation and progress - DOCUMENT phase'"
        echo "  echo 'VALIDATE' > $PHASE_FILE"
        ;;
        
    "VALIDATE")
        echo -e "${GREEN}✅ Phase 5: VALIDATE - Final Validation${NC}"
        echo "Running full test suite for validation..."
        
        # Run tests (adapt command for your language/framework)
        if flutter test; then
            echo ""
            echo "🎉 Task $TASK_ID COMPLETE!"
            echo "All phases successfully completed."
            
            # Clean up phase tracking
            rm -f "$PHASE_FILE"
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
```

#### B. Auto Task Progression Script (`scripts/auto_next_task.sh`)

```bash
#!/bin/bash

# Auto Next Task Script - Automatically moves to the next task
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
NC='\033[0m'

echo -e "${BLUE}🔄 Checking if we should auto-advance to next task...${NC}"

# Function to get current task status from progress.md
get_task_status() {
    local task_id=$1
    grep "| $task_id |" "$PHASES_DIR/phase_1_core_architecture/progress.md" | cut -d'|' -f4 | tr -d ' '
}

# Function to get next task in sequence (adapt for your project)
get_next_task() {
    local current_task=$1
    case $current_task in
        "P1T001") echo "P1T002" ;;
        "P1T002") echo "P1T003" ;;
        "P1T003") echo "P1T004" ;;
        "P1T004") echo "P1T005" ;;
        "P1T005") echo "P1T006" ;;
        # Add your task sequence here
        *) echo "UNKNOWN" ;;
    esac
}

# Function to check if TDD process was followed
check_tdd_compliance() {
    local task_id=$1
    
    # Check if there are recent commits with TDD patterns
    local recent_commits=$(git log --oneline -10 --grep="$task_id")
    
    # Look for RED, GREEN, REFACTOR pattern in commits
    local has_red=$(echo "$recent_commits" | grep -i "RED\|test.*fail\|failing.*test" || true)
    local has_green=$(echo "$recent_commits" | grep -i "GREEN\|implement.*pass\|feat.*$task_id" || true)
    local has_refactor=$(echo "$recent_commits" | grep -i "REFACTOR\|refactor\|docs.*$task_id" || true)
    
    if [[ -n "$has_red" && -n "$has_green" && -n "$has_refactor" ]]; then
        return 0  # TDD process followed
    else
        return 1  # TDD process not followed
    fi
}

# Function to check test coverage for task
check_test_coverage() {
    local task_id=$1
    
    # Add test coverage checks for your specific tasks
    case $task_id in
        "P1T001") 
            # Run specific tests for this task
            flutter test test/unit/core/services/ --reporter=compact > /dev/null 2>&1
            ;;
        # Add more task-specific test checks
        *)
            echo -e "${YELLOW}⚠️  No test coverage check configured for $task_id${NC}"
            return 0
            ;;
    esac
    
    return $?
}

# Function to get task dependencies (adapt for your project)
get_task_dependencies() {
    local task_id=$1
    case $task_id in
        "P1T001") echo "" ;;
        "P1T002") echo "P1T001" ;;
        "P1T003") echo "P1T001" ;;
        # Add your dependency mappings here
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
    local task_file="$PHASES_DIR/phase_1_core_architecture/tasks/${task_id,,}.md"
    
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
        echo -e "${GREEN}🎉 Phase Complete! All tasks finished.${NC}"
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
```

### Step 3: Set Up Git Hooks

#### A. Pre-commit Hook (`.git/hooks/pre-commit`)

```bash
#!/bin/bash

# Pre-commit hook - enforces TDD workflow and quality gates

echo "🔍 Running pre-commit checks..."

# Check for new implementation files without corresponding tests
echo "⚠️  New implementation files detected:"
# Add logic to detect implementation files

echo "Checking for corresponding tests..."
# Add test detection logic

echo "🧪 Running tests..."
# Run your test command (adapt for your language)
if ! flutter test; then
    echo "❌ Tests failed! Fix failing tests before committing."
    exit 1
fi

echo "✅ Pre-commit checks passed!"
```

#### B. Post-commit Hook (`.git/hooks/post-commit`)

```bash
#!/bin/bash

# Post-commit hook - automatically advance to next task when TDD process is complete

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Check if this commit indicates task completion
COMMIT_MSG=$(git log -1 --pretty=%B)

# Look for patterns indicating task completion following TDD
if echo "$COMMIT_MSG" | grep -qi "docs.*P1T.*completion\|feat.*P1T.*complete\|P1T.*COMPLETED"; then
    echo ""
    echo -e "${GREEN}🎯 Task completion detected in commit message${NC}"
    
    # Run the auto next task script
    if [[ -x "$PROJECT_ROOT/scripts/auto_next_task.sh" ]]; then
        echo -e "${BLUE}🔄 Checking for automatic task progression...${NC}"
        "$PROJECT_ROOT/scripts/auto_next_task.sh"
    else
        echo -e "${YELLOW}⚠️  Auto next task script not found or not executable${NC}"
    fi
fi
```

### Step 4: Make Scripts Executable

```bash
chmod +x scripts/tdd_task.sh
chmod +x scripts/auto_next_task.sh
chmod +x .git/hooks/pre-commit
chmod +x .git/hooks/post-commit
```

## TDD Enforcement System

### Phase Definitions

#### 1. RED Phase (🔴)
**Objective**: Write comprehensive failing tests

**Requirements**:
- All tests must fail initially
- Tests cover all requirements and edge cases
- Test structure follows project conventions
- No implementation code written yet

**Validation**:
- Tests exist and fail when run
- Comprehensive coverage of requirements
- Proper test organization and naming

**Commit Pattern**: `test(P1T001): Add failing tests - RED phase`

#### 2. GREEN Phase (🟢)
**Objective**: Minimal implementation to pass tests

**Requirements**:
- All failing tests now pass
- Implementation is minimal and focused
- No premature optimization
- Maintain existing test suite

**Validation**:
- All new tests pass
- No regression in existing tests
- Code compiles and runs correctly

**Commit Pattern**: `feat(P1T001): Implement core functionality - GREEN phase`

#### 3. REFACTOR Phase (🔄)
**Objective**: Clean up and optimize implementation

**Requirements**:
- Improve code quality and structure
- Maintain all passing tests
- Add documentation and comments
- Follow project coding standards

**Validation**:
- All tests still pass
- Code quality improved
- Performance acceptable
- Architecture clean

**Commit Pattern**: `refactor(P1T001): Clean up implementation - REFACTOR phase`

#### 4. DOCUMENT Phase (📚)
**Objective**: Update project documentation and progress

**Requirements**:
- Update task status to COMPLETED
- Update progress tracking files
- Update project dashboard
- Record actual hours and metrics

**Validation**:
- Documentation is current
- Progress accurately tracked
- Metrics recorded

**Commit Pattern**: `docs(P1T001): Update documentation and progress - DOCUMENT phase`

#### 5. VALIDATE Phase (✅)
**Objective**: Final quality assurance and validation

**Requirements**:
- Full test suite passes
- Integration tests pass
- Performance benchmarks met
- Code review criteria satisfied

**Validation**:
- All tests pass
- Quality gates satisfied
- Ready for production

**Triggers**: Automatic advancement to next task

## Automated Task Progression

### Progression Logic

The system automatically advances to the next task when:

1. **Current task is COMPLETED**: Status marked in progress.md
2. **TDD compliance verified**: Git history shows proper RED-GREEN-REFACTOR pattern
3. **Test coverage adequate**: Task-specific tests pass
4. **Dependencies satisfied**: All prerequisite tasks completed
5. **Next task is available**: Status is "NEW" and ready to start

### Validation Checks

#### TDD Compliance Check
```bash
# Looks for commit patterns in git history
has_red=$(git log --oneline -10 --grep="$task_id" | grep -i "RED\|test.*fail")
has_green=$(git log --oneline -10 --grep="$task_id" | grep -i "GREEN\|feat.*$task_id")
has_refactor=$(git log --oneline -10 --grep="$task_id" | grep -i "REFACTOR\|refactor")
```

#### Test Coverage Check
```bash
# Runs task-specific tests to ensure they pass
flutter test test/unit/core/services/service_locator_test.dart --reporter=compact
```

#### Dependency Validation
```bash
# Checks that prerequisite tasks are completed
for dep in $dependencies; do
    dep_status=$(get_task_status "$dep")
    if [[ "$dep_status" != "COMPLETED" ]]; then
        return 1
    fi
done
```

## Project Structure

### Recommended Directory Layout

```
project-root/
├── .claude/                        # TDD workflow state files
│   ├── current_phase_P1T001.txt   # Current TDD phase tracking
│   └── test_count_P1T001.txt      # Test count tracking
├── .git/
│   └── hooks/                      # Git hooks for automation
│       ├── pre-commit              # TDD enforcement
│       └── post-commit             # Auto task progression
├── docs/
│   ├── development/                # Development documentation
│   │   ├── DEVELOPMENT_WORKFLOW.md # This document
│   │   └── tdd_enforcement.md     # TDD enforcement details
│   └── architecture/              # Architecture documentation
├── phases/                        # Phase management system
│   ├── IMPLEMENTATION_STATUS.md   # Live project dashboard
│   ├── README.md                  # Phase management guide
│   └── phase_1_core_architecture/
│       ├── phase_1_overview.md    # Phase objectives
│       ├── progress.md            # Detailed progress tracking
│       └── tasks/                 # Individual task specifications
│           ├── service_locator.md # P1T001: Service Locator task
│           ├── event_bus.md       # P1T005: Event Bus task
│           └── ...                # Other task files
├── scripts/                       # Automation scripts
│   ├── tdd_task.sh               # TDD workflow enforcement
│   ├── auto_next_task.sh         # Automated task progression
│   └── setup_workflow.sh         # Initial setup script
├── src/                          # Source code (adapt to your language)
│   ├── core/                     # Core architecture
│   ├── services/                 # Service layer
│   └── ...                       # Other source directories
└── test/                         # Test suite
    ├── unit/                     # Unit tests
    ├── integration/              # Integration tests
    └── performance/              # Performance tests
```

## Scripts and Automation

### TDD Workflow Script Usage

```bash
# Start or continue TDD workflow for a task
./scripts/tdd_task.sh P1T001

# The script will:
# 1. Show current TDD phase (RED/GREEN/REFACTOR/DOCUMENT/VALIDATE)
# 2. Provide specific guidance for current phase
# 3. Show required commands to advance to next phase
# 4. Automatically advance to next task after VALIDATE completes
```

### Auto Task Progression Usage

```bash
# Manually check for task progression
./scripts/auto_next_task.sh

# This runs automatically via:
# 1. Post-commit git hook (on completion commits)
# 2. TDD workflow script (after VALIDATE phase)
# 3. Manual invocation for debugging
```

## Quality Assurance

### Test Coverage Requirements

- **Unit Tests**: >90% code coverage
- **Integration Tests**: All major workflows covered
- **Performance Tests**: Key operations benchmarked
- **Edge Cases**: Comprehensive error handling

### Code Quality Standards

- **Linting**: Zero linting errors
- **Documentation**: All public APIs documented
- **Architecture**: Consistent patterns and conventions
- **Security**: No security vulnerabilities

### Progress Tracking

#### Task Status Definitions
- **NEW**: Task not started
- **IN_PROGRESS**: Task being worked on
- **COMPLETED**: Task finished and validated
- **BLOCKED**: Task waiting on dependencies

#### Metrics Tracked
- **Estimated vs Actual Hours**: Track estimation accuracy
- **Test Coverage**: Monitor quality metrics
- **Defect Rate**: Track quality over time
- **Velocity**: Measure development speed

## Usage Examples

### Starting a New Task

1. **Check Current Status**:
   ```bash
   # Review project dashboard
   cat phases/IMPLEMENTATION_STATUS.md
   
   # Check if ready for next task
   ./scripts/auto_next_task.sh
   ```

2. **Begin TDD Workflow**:
   ```bash
   # Start RED phase for next task
   ./scripts/tdd_task.sh P1T006
   ```

3. **Follow TDD Cycle**:
   - **RED**: Write failing tests, commit with pattern
   - **GREEN**: Implement minimal solution, commit
   - **REFACTOR**: Clean up code, commit
   - **DOCUMENT**: Update progress, commit
   - **VALIDATE**: System automatically validates and advances

### Handling Issues

#### TDD Phase Issues
```bash
# Check current phase
cat .claude/current_phase_P1T006.txt

# Reset phase if needed
echo "RED" > .claude/current_phase_P1T006.txt

# Continue workflow
./scripts/tdd_task.sh P1T006
```

#### Auto-Progression Issues
```bash
# Debug auto-progression
./scripts/auto_next_task.sh

# Check TDD compliance manually
git log --oneline -10 --grep="P1T006"

# Verify test coverage
flutter test test/unit/core/commands/ --reporter=compact
```

## Troubleshooting

### Common Issues and Solutions

#### Issue: "TDD process not properly followed"
**Cause**: Git commit history doesn't show proper RED-GREEN-REFACTOR pattern
**Solution**: 
- Check commit messages match expected patterns
- Ensure all TDD phases were completed
- Review `check_tdd_compliance()` function logic
- **Common Fix**: TDD patterns mentioned in commit body (not title) aren't detected
  - Update `check_tdd_compliance()` to check full commit messages with `git log --format="%H %s %b"`
  - Original issue: REFACTOR phase in commit body wasn't found by `git log --oneline`

#### Issue: "Test coverage issues"
**Cause**: Task-specific tests are failing
**Solution**:
- Run tests manually to see failures
- Fix failing tests before attempting progression
- Update test coverage check in `check_test_coverage()`

#### Issue: "Dependencies not satisfied"
**Cause**: Prerequisite tasks not marked as COMPLETED
**Solution**:
- Update progress.md with correct task statuses
- Ensure dependency mapping is correct in `get_task_dependencies()`

#### Issue: "Auto-progression not triggering"
**Cause**: Post-commit hook not detecting completion
**Solution**:
- Check commit message patterns
- Verify post-commit hook is executable
- Manually run auto-progression script

#### Issue: "TDD compliance check failing for valid TDD process"
**Cause**: Script only checks commit titles, misses TDD phases in commit bodies
**Symptoms**: 
- Error: "TDD process not properly followed for [TASK] - manual review required"
- All TDD phases were actually completed correctly
**Root Cause**: `check_tdd_compliance()` only uses `git log --oneline` (titles only)
**Solution**:
```bash
# Update check_tdd_compliance() function to examine full commit messages:
local recent_commits_full=$(git log --format="%H %s %b" -10 --grep="$task_id")
local has_refactor=$(echo -e "$recent_commits_oneline\n$recent_commits_full" | grep -i "REFACTOR")
```
**Example Fix Applied**: P1T006 had REFACTOR in commit body, script missed it, auto-progression failed

#### Issue: "Event classes don't conform to Event base class"
**Cause**: Custom event classes in implementations don't extend the system's Event base class
**Symptoms**:
- Compilation errors: "doesn't conform to the bound 'Event' of the type variable 'T'"
- Tests fail with event bus subscription errors
**Root Cause**: Event classes defined in implementation don't inherit from system Event class
**Solution**:
```dart
// Wrong: Custom event class
class CommandRegisteredEvent {
  final String commandId;
  CommandRegisteredEvent(this.commandId);
}

// Right: Extend SystemEvent 
class CommandRegisteredEvent extends SystemEvent {
  CommandRegisteredEvent(String commandId) : super(
    type: 'command.registered',
    data: {'commandId': commandId},
  );
}
```
**Update Tests**: Access data through `event.data['field']` instead of `event.field`

### Debug Commands

```bash
# Check git hooks are working
ls -la .git/hooks/
cat .git/hooks/post-commit

# Verify script permissions
ls -la scripts/
chmod +x scripts/*.sh

# Test TDD compliance check
git log --oneline -10 --grep="P1T001"

# Debug TDD compliance patterns (enhanced)
task_id="P1T006"
recent_commits_oneline=$(git log --oneline -10 --grep="$task_id")
recent_commits_full=$(git log --format="%H %s %b" -10 --grep="$task_id")
echo "$recent_commits_full" | grep -i "REFACTOR"

# Test task status parsing
grep "| P1T001 |" phases/phase_1_core_architecture/progress.md

# Run tests manually
flutter test test/unit/core/services/ --reporter=compact

# Debug auto-progression manually
./scripts/auto_next_task.sh
```

## Adapting for Other Languages/Frameworks

### Language-Specific Adaptations

#### For Node.js/JavaScript:
```bash
# Replace flutter test with:
npm test

# Replace test paths with:
test/unit/services/serviceLocator.test.js
```

#### For Python:
```bash
# Replace flutter test with:
pytest

# Replace test paths with:
tests/unit/core/services/test_service_locator.py
```

#### For Java:
```bash
# Replace flutter test with:
mvn test

# Replace test paths with:
src/test/java/com/example/core/services/ServiceLocatorTest.java
```

### Framework-Specific Modifications

1. **Test Command**: Update test execution commands
2. **Test Paths**: Modify test file path patterns
3. **Coverage Tools**: Integrate language-specific coverage tools
4. **Build Tools**: Add build tool integration (Maven, Gradle, npm)

### Project Structure Adaptations

- Adapt directory structure to language conventions
- Modify import/dependency patterns
- Update documentation templates
- Customize coding standards enforcement

## Conclusion

This automated TDD workflow system provides:

1. **Rigorous Quality Assurance**: Enforced TDD methodology with comprehensive testing
2. **Intelligent Automation**: Automatic task progression with validation
3. **Complete Traceability**: Full audit trail of development process
4. **Developer Productivity**: Minimal manual overhead with maximum quality
5. **Adaptability**: Easily customizable for different languages and frameworks

The system ensures consistent, high-quality development while eliminating the overhead of manual process management and task transitions.

---

**Document Version**: 1.0  
**Last Updated**: 2025-09-02  
**Maintained By**: Development Team  
**Next Review**: When adapting to new projects