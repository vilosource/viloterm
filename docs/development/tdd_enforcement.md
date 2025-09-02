# TDD Workflow Enforcement

This document describes the mechanisms in place to ensure Test-Driven Development practices are followed consistently throughout the ViloTerm project.

## Enforcement Mechanisms

### 1. Interactive Script (`scripts/tdd_task.sh`)

An interactive bash script that guides developers through each TDD phase:
- Tracks current phase for each task
- Verifies tests fail before implementation
- Ensures tests pass after implementation
- Prompts for documentation updates

**Usage:**
```bash
./scripts/tdd_task.sh P1T004 "Content Provider Base Classes"
```

### 2. Git Pre-commit Hook (`.git/hooks/pre-commit`)

Automatically runs before each commit to:
- Verify tests exist for new implementation files
- Run all tests and ensure they pass
- Run Flutter analyzer for code quality
- Warn if documentation isn't updated with code changes

**Note:** The hook is installed locally and not tracked in git. Install with:
```bash
cp docs/development/pre-commit.hook .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
```

### 3. Workflow Checklist (`docs/development/tdd_workflow_checklist.md`)

A comprehensive checklist for each task that includes:
- Step-by-step TDD phases
- Required documentation updates
- Verification questions
- Integration with TodoWrite tool

### 4. TodoWrite Integration

Each task should be broken down into trackable phases:
1. Write failing tests for [feature]
2. Implement [feature] to pass tests
3. Refactor [feature] implementation
4. Update documentation for [feature]
5. Validate all tests passing

### 5. Progress Tracking Requirements

After EVERY task completion, these files MUST be updated:
- `/phases/IMPLEMENTATION_STATUS.md` - Overall project status
- `/phases/phase_1_core_architecture/progress.md` - Phase-specific progress
- `/phases/phase_1_core_architecture/tasks/[task].md` - Individual task status

## Workflow Phases

### RED Phase
**Goal:** Write tests that fail
- Create test file BEFORE any implementation
- Write comprehensive test suite
- Run tests and VERIFY they fail
- Commit with prefix: `test(TASKID):`

### GREEN Phase  
**Goal:** Make tests pass with minimal code
- Write ONLY enough code to pass tests
- No extra features or optimizations
- Run tests and VERIFY they pass
- Commit with prefix: `feat(TASKID):`

### REFACTOR Phase
**Goal:** Improve code quality
- Clean up implementation
- Improve readability and performance
- Run tests after EACH change
- Commit with prefix: `refactor(TASKID):`

### DOCUMENT Phase
**Goal:** Update all tracking documents
- Update status files
- Record test counts and coverage
- Add progress log entries
- Commit with prefix: `docs(TASKID):`

### VALIDATE Phase
**Goal:** Ensure everything works together
- Run full test suite
- Check test coverage (target >90%)
- Verify no regressions
- Final quality checks

## Metrics to Track

For each task, record:
- Number of tests written
- Test coverage percentage
- Actual hours vs estimated
- Any blockers encountered
- Lessons learned

## Common Anti-patterns to Avoid

❌ **Implementation-First Development**
- Writing code before tests
- "I'll add tests later" mentality

❌ **Documentation Lag**
- Completing multiple tasks before updating docs
- Losing track of actual progress

❌ **Incomplete Testing**
- Only testing happy paths
- Missing edge cases
- Low test coverage

❌ **Skipping Phases**
- Going straight from RED to DOCUMENT
- Not refactoring when needed
- Not validating the full system

## Success Criteria

A task is considered properly completed when:
1. Tests were written first and verified to fail
2. Implementation makes all tests pass
3. Code has been refactored for quality
4. All documentation is updated
5. Full test suite still passes
6. Coverage remains >90%

## Continuous Improvement

This workflow should be refined based on:
- Team feedback
- Bottlenecks identified
- Quality metrics
- Development velocity

Review and update these enforcement mechanisms after each phase completion.