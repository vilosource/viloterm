# Task Status Definitions & Workflow Guidelines

## Task Lifecycle Overview

The ViloTerm project uses a structured task lifecycle to ensure quality, consistency, and clear progress tracking. Each task progresses through defined states with specific entry/exit criteria and required actions.

```
    NEW → ANALYSIS → IN_PROGRESS → TESTING → COMPLETED
            ↓            ↓
         BLOCKED      PAUSED
```

## Status Definitions

### NEW
**Definition**: Task has been identified and added to the backlog but no analysis work has been completed.

**Entry Criteria**:
- Task has been created in the project management system
- Task has a title and basic description
- Task has been assigned to a phase

**Required Information**:
- Task ID (e.g., P1T001)
- Task title
- Basic description
- Phase assignment
- Initial priority estimate

**Actions While in NEW**:
- Task is visible in backlog
- Can be prioritized relative to other NEW tasks
- Can be assigned to team members
- Can be scheduled for analysis

**Exit Criteria**:
- Task selected for analysis phase
- Requirements analysis begins

**Who Can Change Status**:
- Project Manager
- Technical Lead
- Assigned Developer

---

### ANALYSIS
**Definition**: Task is undergoing detailed requirements analysis, technical design, and planning.

**Entry Criteria**:
- Task moved from NEW status
- Developer assigned to task
- Task prioritized for current sprint or upcoming work

**Required Actions**:
1. Create detailed task specification document using task template
2. Define specific, testable acceptance criteria
3. Identify dependencies and prerequisite tasks
4. Estimate implementation effort in hours
5. Design technical approach and integration points
6. Identify testing requirements and strategy
7. Review with technical lead or team
8. Update task with detailed information

**Required Information**:
- Detailed requirements specification
- Technical approach documentation
- Effort estimate (hours)
- Dependency identification
- Acceptance criteria checklist
- Testing strategy
- Risk assessment

**Actions While in ANALYSIS**:
- Research and investigation
- Requirement clarification with stakeholders
- Technical design and architecture planning
- Dependency mapping
- Effort estimation refinement

**Exit Criteria**:
- Task specification document completed
- Technical approach approved by technical lead
- Acceptance criteria defined and agreed upon
- Dependencies identified and documented
- Effort estimate finalized
- All blockers resolved or mitigation plans in place

**Who Can Change Status**:
- Assigned Developer (to IN_PROGRESS or BLOCKED)
- Technical Lead (back to NEW if scope changes significantly)

**Typical Duration**: 0.5-2 days depending on task complexity

---

### IN_PROGRESS
**Definition**: Task is actively being worked on by a developer.

**Entry Criteria**:
- Task analysis completed and approved
- All prerequisite tasks completed
- Developer has allocated time to work on task
- No blocking dependencies

**Required Actions**:
1. Create feature branch for development work
2. Begin implementation according to technical specification
3. Write unit tests alongside implementation
4. Update progress regularly (at least daily)
5. Communicate blockers immediately when encountered
6. Follow code quality standards and conventions
7. Update effort estimates if actual work differs significantly

**Required Information**:
- Work in progress branch name
- Daily progress updates
- Current completion percentage
- Any obstacles or challenges encountered
- Updated effort estimates if needed

**Actions While in IN_PROGRESS**:
- Active coding and implementation
- Unit test development
- Progress logging and status updates
- Code review preparation
- Integration planning

**Exit Criteria**:
- Implementation complete according to specification
- Unit tests written and passing
- Code ready for review and testing
- Documentation updated

**Who Can Change Status**:
- Assigned Developer (to TESTING, PAUSED, or BLOCKED)

**Status Update Frequency**: Daily
**Progress Logging**: Required with specific details of work completed

---

### PAUSED
**Definition**: Task work has been temporarily halted due to resource constraints, priority changes, or waiting for external input.

**Entry Criteria**:
- Task was previously IN_PROGRESS
- Work needs to be halted temporarily
- Expectation that work will resume in the future

**Required Actions**:
1. Document reason for pause with expected resolution
2. Document current state of work and next steps
3. Commit work in progress to feature branch
4. Update task with pause reason and expected resume date
5. Identify any work that can be completed by others

**Required Information**:
- Reason for pause
- Expected resume date or conditions
- Current completion state
- Work remaining
- Any handoff information if reassignment needed

**Common Reasons for PAUSE**:
- Waiting for external dependency or resource
- Higher priority work takes precedence
- Waiting for clarification from stakeholders
- Resource temporarily unavailable
- Waiting for infrastructure or tools

**Actions While PAUSED**:
- Monitor conditions for resumption
- Update expected resume date if it changes
- Communicate with stakeholders about impact

**Exit Criteria**:
- Pause reason resolved
- Resource available to resume work
- Dependencies satisfied

**Who Can Change Status**:
- Assigned Developer
- Project Manager
- Technical Lead

**Review Frequency**: Weekly review of all paused tasks

---

### BLOCKED
**Definition**: Task cannot proceed due to an impediment that requires external resolution.

**Entry Criteria**:
- Task work has encountered a blocking issue
- Developer cannot proceed without external help
- Blocker is beyond the developer's control to resolve

**Required Actions**:
1. Document blocking issue in detail
2. Identify blocker type and escalation path
3. Notify appropriate stakeholders immediately
4. Estimate impact on timeline and dependencies
5. Identify workarounds or alternative approaches
6. Update task status with blocker information
7. Escalate according to escalation matrix

**Required Information**:
- Detailed blocker description
- Blocker category (technical, resource, external, etc.)
- Impact assessment on current task and dependent tasks
- Escalation actions taken
- Expected resolution timeline
- Alternative approaches considered

**Common Blocker Types**:
- **Technical**: API unavailable, environment issues, tool problems
- **Resource**: Waiting for expert input, hardware unavailable
- **External**: Third-party service issues, external team dependencies
- **Requirements**: Unclear or conflicting requirements
- **Infrastructure**: Development environment problems

**Actions While BLOCKED**:
- Daily follow-up on blocker resolution
- Communication with stakeholders about impact
- Work on alternative tasks if possible
- Update blocker status and resolution progress

**Exit Criteria**:
- Blocking issue resolved
- Workaround implemented and approved
- Alternative approach approved and ready to implement

**Who Can Change Status**:
- Assigned Developer (when blocker resolved)
- Technical Lead
- Project Manager

**Escalation Timeline**: 
- Immediate notification for critical blockers
- Daily updates on blocker resolution progress
- Weekly review if blocker persists

---

### TESTING
**Definition**: Task implementation is complete and undergoing validation against acceptance criteria.

**Entry Criteria**:
- Implementation complete according to specification
- Unit tests written and passing
- Code committed to feature branch
- Ready for comprehensive testing

**Required Actions**:
1. Run complete test suite (unit + integration)
2. Validate against all acceptance criteria
3. Perform manual testing of user workflows
4. Create pull request for code review
5. Address any issues found during testing
6. Update documentation as needed
7. Verify performance criteria if applicable

**Required Information**:
- Test results and coverage metrics
- Acceptance criteria validation checklist
- Code review status
- Any bugs or issues discovered
- Performance test results if applicable

**Testing Activities**:
- **Unit Testing**: All unit tests pass with adequate coverage
- **Integration Testing**: Integration points validated
- **Manual Testing**: User workflows tested manually
- **Performance Testing**: Performance criteria verified
- **Security Testing**: Security requirements validated (if applicable)
- **Code Review**: Peer review completed and approved

**Actions While in TESTING**:
- Execute test plans systematically
- Document any issues discovered
- Fix bugs and retest
- Respond to code review feedback
- Update implementation if needed

**Exit Criteria**:
- All acceptance criteria validated and passing
- Code review approved
- All tests passing (unit, integration, manual)
- Performance requirements met
- Security requirements met (if applicable)
- Documentation updated and accurate

**Who Can Change Status**:
- Assigned Developer (to COMPLETED or back to IN_PROGRESS if issues found)
- Code Reviewer (back to IN_PROGRESS if changes needed)
- QA Lead (validation of testing completeness)

**Typical Duration**: 0.5-1.5 days depending on task complexity

---

### COMPLETED
**Definition**: Task has been fully implemented, tested, and integrated into the main codebase.

**Entry Criteria**:
- All acceptance criteria met and verified
- All tests passing
- Code reviewed and approved
- Documentation updated
- Changes merged to main branch

**Required Actions**:
1. Final verification that all acceptance criteria are met
2. Merge approved pull request to main branch
3. Update task documentation with completion notes
4. Notify stakeholders of completion
5. Update any dependent tasks
6. Archive task artifacts appropriately

**Required Information**:
- Final completion verification
- Merge commit hash
- Completion date and time
- Final effort actual vs. estimated
- Any lessons learned or notes for future reference

**Completion Verification**:
- [ ] All functional requirements implemented
- [ ] All acceptance criteria verified
- [ ] Code review completed and approved
- [ ] All tests passing (unit, integration, system)
- [ ] Documentation updated
- [ ] Performance requirements met
- [ ] Security requirements met (if applicable)
- [ ] Changes merged to main branch
- [ ] Stakeholders notified

**Actions After COMPLETED**:
- Task considered done and closed
- Metrics collected for velocity tracking
- Lessons learned documented
- Knowledge sharing if applicable

**Who Can Change Status**:
- Assigned Developer (final completion)
- Technical Lead (completion verification)
- Project Manager (acceptance and sign-off)

**No Exit Criteria**: COMPLETED is a final state

---

## Status Transition Rules & Validation

### Valid Transitions

| From Status | To Status | Trigger | Who Can Execute |
|------------|-----------|---------|-----------------|
| NEW | ANALYSIS | Task prioritized for work | PM, TL, Dev |
| NEW | BLOCKED | Blocker discovered during planning | PM, TL, Dev |
| ANALYSIS | IN_PROGRESS | Analysis complete, ready to code | Dev |
| ANALYSIS | BLOCKED | Blocker discovered during analysis | Dev, TL |
| ANALYSIS | NEW | Scope changed significantly | TL, PM |
| IN_PROGRESS | TESTING | Implementation complete | Dev |
| IN_PROGRESS | PAUSED | Work temporarily halted | Dev, PM, TL |
| IN_PROGRESS | BLOCKED | Impediment encountered | Dev |
| PAUSED | IN_PROGRESS | Ready to resume work | Dev, PM, TL |
| PAUSED | BLOCKED | Pause reason becomes a blocker | Dev, PM, TL |
| BLOCKED | ANALYSIS | Blocker resolved, needs re-analysis | Dev, TL |
| BLOCKED | IN_PROGRESS | Blocker resolved, can continue | Dev |
| BLOCKED | NEW | Scope changed due to blocker | TL, PM |
| TESTING | COMPLETED | All tests pass, criteria met | Dev, TL |
| TESTING | IN_PROGRESS | Issues found, need fixes | Dev, Reviewer |

### Invalid Transitions

These transitions are not allowed without going through intermediate states:
- NEW → IN_PROGRESS (must go through ANALYSIS)
- NEW → TESTING (must implement first)
- NEW → COMPLETED (must complete full lifecycle)
- ANALYSIS → TESTING (must implement first)
- ANALYSIS → COMPLETED (must implement and test)
- Any status → NEW (except from ANALYSIS with significant scope change)

### Status Change Notifications

**Required Notifications**:
- NEW → ANALYSIS: Notify assignee and technical lead
- IN_PROGRESS → BLOCKED: Immediate notification to technical lead and PM
- BLOCKED → Any: Notify all stakeholders when blocker resolved
- TESTING → COMPLETED: Notify PM and update dependent task owners
- Any → PAUSED: Notify PM and stakeholders about timeline impact

## Quality Gates by Status

### ANALYSIS Quality Gate
- [ ] Task specification document complete
- [ ] Acceptance criteria defined and specific
- [ ] Technical approach reviewed and approved
- [ ] Dependencies identified and documented
- [ ] Effort estimate provided and reasonable
- [ ] Risk assessment completed

### IN_PROGRESS Quality Gate
- [ ] Daily progress updates provided
- [ ] Code follows established conventions
- [ ] Unit tests written alongside implementation
- [ ] Feature branch created and commits regular
- [ ] Any blockers communicated immediately

### TESTING Quality Gate
- [ ] All unit tests passing
- [ ] Integration tests covering key scenarios
- [ ] Manual testing completed for user workflows
- [ ] Code review initiated and feedback addressed
- [ ] Performance requirements validated
- [ ] Documentation updated

### COMPLETED Quality Gate
- [ ] All acceptance criteria verified
- [ ] Code review approved by designated reviewer
- [ ] All automated tests passing
- [ ] Manual testing sign-off completed
- [ ] Documentation updated and accurate
- [ ] Changes merged to main branch
- [ ] Post-completion verification performed

## Metrics & Reporting

### Status Duration Metrics
- **Analysis Time**: Time spent in ANALYSIS status
- **Implementation Time**: Time spent in IN_PROGRESS status
- **Testing Time**: Time spent in TESTING status
- **Total Lead Time**: Time from NEW to COMPLETED
- **Blocked Time**: Total time spent in BLOCKED status
- **Cycle Time**: Time from IN_PROGRESS to COMPLETED

### Status Distribution
- **Current Status Distribution**: Number of tasks in each status
- **Status Flow Efficiency**: Percentage of time in value-adding states
- **Blocker Frequency**: Number of tasks blocked per sprint
- **Completion Rate**: Tasks completed per time period

### Quality Metrics by Status
- **Rework Rate**: Tasks returning from TESTING to IN_PROGRESS
- **Blocker Resolution Time**: Average time to resolve blockers
- **Analysis Accuracy**: How often estimates match actuals
- **Test Effectiveness**: Defects found in TESTING vs. production

---

**Document Version**: 1.0  
**Last Updated**: [Current Date]  
**Next Review**: [Review Date]  
**Owner**: Project Management Team