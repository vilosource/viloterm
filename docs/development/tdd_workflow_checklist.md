# TDD Workflow Checklist

## Task Development Checklist

For each task (P1TXXX), complete ALL steps in order:

### ⬜ 1. RED Phase
- [ ] Create test file: `/test/unit/...`
- [ ] Write comprehensive test suite
- [ ] Run tests: `flutter test test/unit/...`
- [ ] Verify ALL tests FAIL ❌
- [ ] Commit: `git commit -m "test(P1TXXX): Add failing tests for [feature]"`

### ⬜ 2. GREEN Phase  
- [ ] Create implementation file(s): `/lib/...`
- [ ] Write minimal code to pass tests
- [ ] Run tests: `flutter test test/unit/...`
- [ ] Verify ALL tests PASS ✅
- [ ] Record test count in tracking
- [ ] Commit: `git commit -m "feat(P1TXXX): Implement [feature] - X tests passing"`

### ⬜ 3. REFACTOR Phase
- [ ] Improve code quality (if needed)
- [ ] Run tests after EACH change
- [ ] Verify tests STILL PASS ✅
- [ ] Run linter: `flutter analyze`
- [ ] Commit: `git commit -m "refactor(P1TXXX): [what was improved]"`

### ⬜ 4. DOCUMENT Phase
- [ ] Update `/phases/IMPLEMENTATION_STATUS.md`:
  - [ ] Update task status to COMPLETED
  - [ ] Update progress percentage
  - [ ] Update test count
- [ ] Update `/phases/phase_1_core_architecture/progress.md`:
  - [ ] Update task table
  - [ ] Add daily log entry
  - [ ] Update metrics
- [ ] Update task file `/phases/phase_1_core_architecture/tasks/[task].md`:
  - [ ] Status: COMPLETED
  - [ ] Actual hours
  - [ ] Completion date
- [ ] Commit: `git commit -m "docs(P1TXXX): Update progress tracking"`

### ⬜ 5. VALIDATE Phase
- [ ] Run full test suite: `flutter test`
- [ ] Verify no regressions
- [ ] Check test coverage: `flutter test --coverage`
- [ ] Verify >90% coverage maintained

## Automation Helpers

### Pre-commit Hook
Add to `.git/hooks/pre-commit`:
```bash
#!/bin/bash
flutter test || exit 1
flutter analyze || exit 1
```

### Task Template Script
Create `/scripts/new_task.sh`:
```bash
#!/bin/bash
TASK_ID=$1
echo "Creating TDD structure for $TASK_ID..."
mkdir -p test/unit/...
mkdir -p lib/...
echo "Remember: Write tests FIRST!"
```

## Verification Questions

Before moving to next phase, ask yourself:
1. Did I write tests BEFORE implementation?
2. Did I see tests FAIL before they passed?
3. Did I update documentation IMMEDIATELY after task completion?
4. Are all tests still passing?
5. Is coverage still >90%?

## Task Tracking Integration

Use TodoWrite tool with this structure:
1. "Write failing tests for [feature]" 
2. "Implement [feature] to pass tests"
3. "Refactor [feature] implementation"
4. "Update documentation for [feature]"
5. "Validate all tests passing"

This ensures each phase is explicitly tracked.