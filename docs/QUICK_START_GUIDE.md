# Quick Start Guide: Automated TDD Workflow System

## 🚀 TL;DR - Get Started in 5 Minutes

This guide helps you recreate the automated TDD workflow system in any new project.

## Prerequisites

- Git repository
- Command line access (bash)
- Test framework for your language (Jest, pytest, JUnit, flutter test, etc.)

## Step 1: Copy Core Files (2 minutes)

### A. Create Directory Structure
```bash
mkdir -p phases/phase_1_core/{tasks,templates}
mkdir -p scripts
mkdir -p docs/development
mkdir -p .claude
```

### B. Copy Essential Scripts

**`scripts/tdd_task.sh`** - Main TDD workflow controller:
```bash
#!/bin/bash
# [Copy from DEVELOPMENT_WORKFLOW.md - TDD Workflow Script section]
```

**`scripts/auto_next_task.sh`** - Automatic task progression:
```bash
#!/bin/bash  
# [Copy from DEVELOPMENT_WORKFLOW.md - Auto Task Progression Script section]
```

**`.git/hooks/post-commit`** - Auto-trigger on completion:
```bash
#!/bin/bash
# [Copy from DEVELOPMENT_WORKFLOW.md - Post-commit Hook section]
```

### C. Make Executable
```bash
chmod +x scripts/*.sh
chmod +x .git/hooks/post-commit
```

## Step 2: Customize for Your Project (2 minutes)

### A. Update Task Sequence in `auto_next_task.sh`
```bash
get_next_task() {
    local current_task=$1
    case $current_task in
        "TASK001") echo "TASK002" ;;
        "TASK002") echo "TASK003" ;;
        # Add your tasks here
        *) echo "UNKNOWN" ;;
    esac
}
```

### B. Update Test Commands
Replace `flutter test` with your test command:
- Node.js: `npm test` 
- Python: `pytest`
- Java: `mvn test`
- .NET: `dotnet test`

### C. Update Test Paths
Replace Flutter test paths with yours:
```bash
# Flutter example:
flutter test test/unit/core/services/

# Node.js example:  
npm test -- test/unit/services/

# Python example:
pytest tests/unit/services/
```

## Step 3: Create Project Structure (1 minute)

### A. Phase Management Files

**`phases/IMPLEMENTATION_STATUS.md`**:
```markdown
# Project Implementation Status

## Current Status
**Active Phase**: Phase 1  
**Progress**: 0% complete (0/10 tasks)  
**Status**: Planning

## Task Overview
| Task | Status | Progress | Tests |
|------|--------|----------|--------|
| TASK001 | NEW | 0% | - |
| TASK002 | NEW | 0% | - |
```

**`phases/phase_1_core/progress.md`**:
```markdown
# Phase 1 Progress

| Task ID | Task Name | Status | Progress |
|---------|-----------|--------|----------|
| TASK001 | First Task | NEW | 0% |
| TASK002 | Second Task | NEW | 0% |
```

### B. Task Specifications

**`phases/phase_1_core/tasks/task001.md`**:
```markdown
# TASK001: Your First Task

## Objective
Describe what this task accomplishes

## Requirements
- Requirement 1
- Requirement 2

## Success Criteria
- [ ] All tests pass
- [ ] Feature implemented
- [ ] Documentation updated
```

## Usage

### Start First Task
```bash
./scripts/tdd_task.sh TASK001
```

### Follow TDD Cycle
1. **RED**: Write failing tests → commit
2. **GREEN**: Make tests pass → commit  
3. **REFACTOR**: Clean up code → commit
4. **DOCUMENT**: Update progress → commit
5. **VALIDATE**: System auto-advances to next task!

### Example Workflow
```bash
# 1. Start TDD workflow
./scripts/tdd_task.sh TASK001

# 2. RED Phase - Write failing tests
echo "RED" > .claude/current_phase_TASK001.txt
# ... write tests ...
git add -A && git commit -m "test(TASK001): Add failing tests - RED phase"

# 3. GREEN Phase - Implement
echo "GREEN" > .claude/current_phase_TASK001.txt  
# ... implement code ...
git add -A && git commit -m "feat(TASK001): Implement functionality - GREEN phase"

# 4. Continue through REFACTOR, DOCUMENT, VALIDATE
# System automatically advances to TASK002!
```

## Language-Specific Examples

### Node.js/JavaScript
```bash
# Update test command in scripts:
npm test

# Test paths:
test/unit/services/userService.test.js
```

### Python
```bash
# Update test command:
pytest

# Test paths: 
tests/unit/services/test_user_service.py
```

### Java
```bash
# Update test command:
mvn test

# Test paths:
src/test/java/com/example/services/UserServiceTest.java
```

## Verification

Test your setup:

1. **TDD Script**: `./scripts/tdd_task.sh TASK001`
2. **Auto Progression**: `./scripts/auto_next_task.sh`  
3. **Git Hooks**: Make a commit and check post-commit runs

## Benefits You'll Get

✅ **Enforced TDD**: No shortcuts, proper test-first development  
✅ **Auto Progression**: No manual task switching  
✅ **Quality Gates**: Tests must pass before advancing  
✅ **Full Traceability**: Complete audit trail  
✅ **Consistent Process**: Same workflow every time  

## Common Customizations

### Custom Task Naming
```bash
# Instead of P1T001, use:
"FEATURE-001", "STORY-123", "EPIC-01", etc.
```

### Custom Phases  
```bash
# Add phases like:
"DESIGN" → "RED" → "GREEN" → "REFACTOR" → "REVIEW" → "DEPLOY"
```

### Integration with CI/CD
```bash
# Add to post-commit hook:
# - Trigger CI pipeline
# - Update project management tools
# - Send notifications
```

## Need Help?

### Quick Troubleshooting

**Auto-progression not working?**
```bash
# 1. Check if TDD phases are in commit messages (not just titles)
git log --format="%H %s %b" -3 --grep="TASK001" | grep -i "RED\|GREEN\|REFACTOR"

# 2. Run auto-progression manually to see detailed error
./scripts/auto_next_task.sh

# 3. Ensure scripts are executable
chmod +x scripts/*.sh
```

**Event system compilation errors?**
- Make sure custom event classes extend `SystemEvent` 
- Update tests to use `event.data['field']` instead of `event.field`

### More Help

1. **Check the detailed guide**: [DEVELOPMENT_WORKFLOW.md](DEVELOPMENT_WORKFLOW.md)
2. **Debug with**: `./scripts/auto_next_task.sh` 
3. **Check git logs**: `git log --oneline -10 --grep="TASK001"`
4. **Verify hooks**: `ls -la .git/hooks/`

---

**Ready to go!** Your automated TDD workflow is set up. Start with `./scripts/tdd_task.sh TASK001` and watch the magic happen! 🎉