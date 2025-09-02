# Task Tracking Guidelines

## Overview

This document provides detailed guidelines for manually tracking task progress in the ViloTerm project. Until automated tools are implemented, consistent manual tracking ensures visibility, accountability, and project success.

## Daily Task Tracking Workflow

### Developer Daily Checklist

**Start of Day**:
1. Review your assigned tasks in the current phase progress.md
2. Update any tasks that changed status overnight
3. Plan your work priorities for the day
4. Check for any new blockers or dependencies

**During Work**:
1. Update task progress when significant milestones are reached
2. Log any issues, decisions, or blockers immediately
3. Update time estimates if actual effort differs from estimated
4. Communicate blockers or help needed to team

**End of Day**:
1. Update progress percentage and status for active tasks
2. Log specific accomplishments and challenges
3. Update next-day plans and priorities
4. Commit work in progress to feature branches

### Progress Update Format

When updating task progress, use this consistent format:

```markdown
| Date | Status | Progress | Hours | Comment | Blockers |
|------|--------|----------|-------|---------|----------|
| 2024-01-15 | IN_PROGRESS | 60% | 8h | Completed API design and unit tests. Starting integration. | None |
```

**Required Fields**:
- **Date**: ISO format (YYYY-MM-DD)
- **Status**: Current status from defined lifecycle
- **Progress**: Percentage complete (0-100%)
- **Hours**: Hours worked on task today
- **Comment**: Specific accomplishments and next steps
- **Blockers**: Current impediments or "None"

### Comment Quality Standards

**Good Comments**:
- "Implemented user authentication service. Added JWT token generation and validation. Next: integrate with UI components."
- "Completed 15 unit tests for terminal service. Found and fixed 2 edge case bugs. Starting SSH integration tomorrow."
- "Analyzed requirements for markdown renderer. Identified 3 external libraries to evaluate. Meeting with TL tomorrow for decision."

**Poor Comments**:
- "Made progress"
- "Working on it"
- "Some issues"
- "Almost done"

## Phase Progress Tracking

### Progress Document Structure

Each phase should maintain a `progress.md` file with this structure:

```markdown
# Phase X Progress Tracking

## Overall Phase Status
**Current Week**: 2 of 4
**Progress**: 35% complete
**Status**: On Track
**Last Updated**: 2024-01-15

## Task Status Overview
| Task ID | Task Name | Status | Progress | Assignee | Est. Hours | Actual Hours | Comments |
|---------|-----------|--------|----------|-----------|------------|--------------|----------|

## Weekly Updates
### Week 2 Summary (Jan 8-12, 2024)
**Completed Tasks**:
- P1T001: Service Locator implementation

**In Progress**:
- P1T002: Plugin System (75% complete)

**Blockers**:
- None currently

**Next Week Plan**:
- Complete P1T002
- Begin P1T003 Event System

## Daily Progress Log
[Detailed daily updates from team members]
```

### Status Calculation Guidelines

**Task Progress Percentage**:
- 0%: Task not started
- 25%: Analysis complete, implementation starting
- 50%: Core implementation in progress
- 75%: Implementation mostly complete, testing started
- 90%: Testing complete, review in progress
- 100%: Task completed and merged

**Phase Progress Calculation**:
```
Phase Progress = (Sum of all task progress * task weight) / Total task weight
```

**Phase Status Determination**:
- **On Track**: Progress >= expected progress for timeline
- **At Risk**: Progress 10-20% behind expected
- **Behind Schedule**: Progress >20% behind expected

## Weekly Sprint Tracking

### Sprint Planning Process

1. **Monday Morning**: Sprint planning meeting
   - Review previous week's accomplishments
   - Plan current week's priorities
   - Assign tasks and estimate capacity
   - Identify risks and dependencies

2. **Wednesday Mid-week**: Sprint check-in
   - Review progress against weekly goals
   - Address any emerging blockers
   - Adjust priorities if needed

3. **Friday End-of-week**: Sprint retrospective
   - Document completed work
   - Identify lessons learned
   - Plan improvements for next week

### Sprint Documentation

Create a new section in progress.md for each sprint:

```markdown
## Sprint X: [Sprint Name] (Week Y)

### Sprint Goals
1. Complete service locator implementation
2. Begin plugin system development
3. Resolve external dependency issues

### Sprint Commitment
| Task ID | Task Name | Assignee | Estimated Hours | Status |
|---------|-----------|----------|-----------------|---------|

### Daily Standups
#### Monday, Jan 8
**Completed Yesterday**: [Weekend work if any]
**Today's Plan**: [Daily goals]
**Blockers**: [Current impediments]

### Sprint Results
**Completed**: X tasks
**In Progress**: Y tasks  
**Not Started**: Z tasks
**Sprint Goal Achievement**: [Met/Partially Met/Not Met]
```

## Blocker Management

### Blocker Identification Process

**When to Log a Blocker**:
- Cannot proceed with current task
- Waiting for external dependency
- Need help or expertise from team member
- Technical issue preventing progress
- Requirements clarification needed

### Blocker Escalation Matrix

| Blocker Type | Immediate Action | 24hr Action | 48hr Action |
|--------------|------------------|-------------|-------------|
| Technical Issue | Log in task tracker | Consult team member | Escalate to tech lead |
| External Dependency | Contact external party | Follow up | Escalate to PM |
| Resource Needed | Request from team | Formal request | Escalate to PM |
| Requirements Unclear | Contact stakeholder | Schedule clarification meeting | Escalate to product owner |

### Blocker Documentation

```markdown
## Blocker Log

| Date | Task ID | Blocker Description | Impact | Action Taken | Owner | ETA |
|------|---------|-------------------|---------|---------------|-------|-----|
| 2024-01-15 | P1T002 | External API documentation unavailable | Cannot implement integration | Contacted vendor support | John | 2024-01-17 |
```

## Quality Tracking

### Code Quality Metrics

Track these metrics weekly:

**Test Coverage**:
```markdown
### Test Coverage Report - Week X
| Component | Unit Tests | Integration Tests | Coverage % |
|-----------|------------|------------------|------------|
| Service Locator | 15 tests | 5 tests | 95% |
| Plugin Manager | 8 tests | 3 tests | 87% |
```

**Code Review Metrics**:
```markdown
### Code Review Summary - Week X
| Developer | PRs Created | PRs Reviewed | Review Comments | Time to Approval |
|-----------|-------------|--------------|-----------------|------------------|
| Alice | 3 | 5 | 12 | 18 hours avg |
| Bob | 2 | 4 | 8 | 24 hours avg |
```

### Defect Tracking

```markdown
### Defect Log
| Date Found | Task ID | Severity | Description | Found By | Fixed By | Status |
|------------|---------|----------|-------------|----------|----------|---------|
| 2024-01-15 | P1T001 | Medium | Memory leak in service disposal | Alice | Bob | Fixed |
```

**Severity Levels**:
- **Critical**: System crashes, data loss
- **High**: Major functionality broken
- **Medium**: Minor functionality issues
- **Low**: UI/UX issues, non-functional problems

## Reporting & Communication

### Daily Updates

**Team Slack/Email Format**:
```
Subject: Daily Update - [Your Name] - [Date]

Yesterday's Accomplishments:
- Completed: [Specific achievements]
- Progress: [Task ID] now at [%] complete

Today's Plan:
- Focus: [Primary task and goal]
- Secondary: [Backup tasks if time permits]

Blockers & Help Needed:
- [Any impediments or requests for assistance]

Estimated Day Completion: [Task ID] at [expected %]
```

### Weekly Reports

**Weekly Team Summary**:
```markdown
# Week X Summary - [Date Range]

## Team Accomplishments
- [Major achievement 1]
- [Major achievement 2]

## Metrics
- Tasks Completed: X
- Code Coverage: Y%
- Blockers Resolved: Z

## Next Week Focus
- [Primary objective 1]
- [Primary objective 2]

## Risks & Concerns
- [Any issues requiring attention]
```

### Stakeholder Updates

**Monthly Stakeholder Report**:
```markdown
# Phase X Progress Report - [Month Year]

## Executive Summary
[High-level progress and key outcomes]

## Milestone Status
| Milestone | Target Date | Actual/Forecast Date | Status |
|-----------|-------------|----------------------|---------|

## Key Achievements
- [Business-relevant accomplishment 1]
- [Business-relevant accomplishment 2]

## Challenges & Resolutions
- [Challenge and how it was addressed]

## Next Month Outlook
- [What stakeholders can expect]

## Resource Needs
- [Any additional resources required]
```

## Tools & Utilities

### Progress Calculation Helpers

**Task Weight Calculation**:
```
Task Weight = Base Hours * Complexity Multiplier * Risk Multiplier

Complexity Multiplier:
- Simple: 1.0
- Medium: 1.2
- Complex: 1.5

Risk Multiplier:
- Low Risk: 1.0
- Medium Risk: 1.1
- High Risk: 1.3
```

**Velocity Calculation**:
```
Sprint Velocity = Total Story Points Completed / Sprint Duration
Team Velocity = Average of last 3 sprint velocities
Capacity Planning = Team Velocity * Available Hours / Standard Hours
```

### Status Validation Checklist

**Before Changing Task Status**:
- [ ] Exit criteria for current status met
- [ ] Entry criteria for new status satisfied
- [ ] All required documentation updated
- [ ] Stakeholders notified if required
- [ ] Progress percentage reflects new status
- [ ] Comments explain the status change reason

### Common Tracking Mistakes to Avoid

**Status Updates**:
- ❌ Changing status without meeting exit criteria
- ❌ Skipping required documentation updates
- ❌ Vague or uninformative progress comments
- ❌ Not updating progress percentage with status
- ❌ Forgetting to notify stakeholders of blockers

**Progress Estimates**:
- ❌ Overly optimistic progress percentages
- ❌ Not updating estimates when scope changes
- ❌ Ignoring time spent on analysis and testing
- ❌ Not accounting for integration complexity

**Communication**:
- ❌ Not reporting blockers immediately
- ❌ Waiting too long between progress updates
- ❌ Not providing specific accomplishment details
- ❌ Missing stakeholder update obligations

## Automation Preparation

### Data Structure Standards

To prepare for future automation, maintain consistent data structures:

**Task ID Format**: `P[Phase]T[Number]` (e.g., P1T001, P2T015)
**Date Format**: ISO 8601 (YYYY-MM-DD)
**Progress Format**: Integer percentage (0-100)
**Status Format**: Exact text from status definitions
**Hours Format**: Decimal hours (e.g., 2.5h)

### File Organization

**Consistent Naming**:
- Phase overview: `phase_[X]_overview.md`
- Progress tracking: `progress.md` (in each phase directory)
- Task specifications: `[task_id]_[description].md`

**Standard Headers**:
Use consistent markdown headers for easier parsing:
- `## Task Status Overview`
- `## Weekly Updates`
- `## Daily Progress Log`
- `## Blocker Log`

This manual tracking system provides the foundation for consistent project management while preparing for future automation and tooling improvements.

---

**Document Version**: 1.0  
**Last Updated**: [Current Date]  
**Next Review**: [Review Date]