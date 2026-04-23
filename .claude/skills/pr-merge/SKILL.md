---
name: pr-merge
description: Automatically review, fix, and merge open PRs across repositories
examples:
  - pr-merge user-service
  - pr-merge user-service,auth-service,web-app
  - pr-merge all
  - pr-merge --team backend
  - pr-merge user-service --dry-run
  - pr-merge user-service --manual
---

# /pr-merge - Automated PR Merging

Automatically review, fix, and merge open pull requests using intelligent agent-based workflow.

## Usage

```bash
# Single repository
/pr-merge user-service

# Multiple repositories (comma-separated)
/pr-merge user-service,auth-service,web-app

# All repositories with open PRs
/pr-merge all

# All repositories for specific team
/pr-merge --team backend

# Dry run (preview actions without executing)
/pr-merge user-service --dry-run

# Manual mode (confirm each PR)
/pr-merge user-service --manual

# Limit number of PRs processed
/pr-merge user-service --max-prs 10
```

## What It Does

The `/pr-merge` skill spawns an **orchestrator agent** that:

1. **Discovers** all open PRs in target repositories
2. **Processes sequentially** (one PR at a time per repo, prevents conflicts)
3. **Creates tracking issue** for progress monitoring
4. **Reviews** each PR with intelligent risk assessment
5. **Routes** based on risk level:
   - **Low risk** → Auto-approve and merge
   - **Medium risk** → Auto-fix (rebase, linting, tests) → Approve → Merge
   - **High risk** → Deep security review (Opus) → Human decision
6. **Updates** tracking issue with progress
7. **Reports** final results

## Agent Workflow

```
User invokes /pr-merge
          ↓
┌─────────────────────────────┐
│ pr-merge-orchestrator       │ ← Coordinates everything
│ (Haiku, fast)               │
└─────────┬───────────────────┘
          │ For each PR:
          ▼
┌─────────────────────────────┐
│ pr-reviewer                 │ ← Analyzes PR, assesses risk
│ (Sonnet, intelligent)       │
└─────────┬───────────────────┘
          │ Routes based on risk:
    ┌─────┼─────┬─────────┐
    │Low  │Med  │High     │
    ▼     ▼     ▼         ▼
  Approve  Fix   Deep    Skip
           ↓     Review   (label)
         Tests   ↓
           ↓   Decision
         Approve  ↓
           ↓   Merge/Block
         Merge
```

## Risk Levels

**Low Risk (40%)** - Auto-merge:
- Infrastructure-only (<5 files, <100 lines)
- Documentation updates
- Dependency version bumps
- All tests passing
- **Cost:** ~$0.005 per PR

**Medium Risk (45%)** - Auto-fix then merge:
- Code changes (5-20 files, <500 lines)
- Fixable issues (rebase, linting, tests)
- Business logic changes
- **Cost:** ~$0.035 per PR

**High Risk (15%)** - Deep review:
- Large changes (>20 files or >500 lines)
- Security-sensitive paths (auth, payment)
- Database migrations
- Breaking API changes
- **Cost:** ~$0.335 per PR (Opus analysis)

## Auto-Fix Capabilities

The `pr-fixer` agent can automatically fix:

✅ **Rebase** - Bring PR up to date with base branch  
✅ **Linting** - Apply code formatting (Spotless, ESLint, Prettier)  
✅ **Simple conflicts** - Resolve deterministic conflicts (imports, whitespace)  
✅ **Test fixes** - Common patterns (timeouts, hardcoded dates, missing mocks)  
✅ **Trigger CI** - Re-run missing workflows

**Limits:**
- Max 3 rebase attempts
- Max 5 test fix attempts  
- 10-minute timeout per fix
- If exceeded → Label `auto-fix-failed` and skip

## Auto-Approval

Controlled by team-specific configuration. **Default: DISABLED**

When enabled, auto-approves PRs that meet criteria:
- Risk level: low
- Files changed: ≤5
- Lines changed: ≤100
- All tests passing
- Only infrastructure/docs/config files
- No security-sensitive paths

See team config to enable/customize:
```
templates/team-configs/{team}/.claude/agents/pr-merge-config.yaml
```

## Execution Modes

**Auto Mode (default):**
```bash
/pr-merge user-service
```
Fully automated, no interaction required. Agent processes all PRs.

**Manual Mode:**
```bash
/pr-merge user-service --manual
```
Prompts for confirmation before each action:
```
About to process PR #12: Add user validation
Risk Level: medium
Recommended Action: auto-fix (rebase, linting)

Proceed? [y/N]
```

**Dry Run Mode:**
```bash
/pr-merge user-service --dry-run
```
Previews all actions without executing:
```
[DRY RUN] Would process 8 PRs in user-service
[DRY RUN] PR #6 (low risk) → auto-merge
[DRY RUN] PR #12 (medium risk) → auto-fix then merge
[DRY RUN] PR #25 (high risk) → deep review with Opus
...
```

## Tracking Issue

The orchestrator creates a tracking issue for progress:

```markdown
# PR Merge Progress: user-service

**Status:** In Progress (3/8 PRs processed)
**Started:** 2026-04-22 10:00:00
**ETA:** 10:45:00

## Progress

- [x] #6: Add JWT validation (merged)
- [x] #8: Update dependencies (merged)
- [x] #12: Fix auth bug (merged)
- [ ] #15: Refactor service layer (in progress: fixing tests)
- [ ] #18: Add metrics endpoint (queued)
- [ ] #22: Update OpenAPI spec (queued)
- [ ] #25: Database migration (queued)
- [ ] #30: Performance optimization (queued)

## Summary

**Merged:** 3
**Needs Review:** 0
**In Progress:** 1
**Queued:** 4
**Failed:** 0

---
🤖 Auto-updated by pr-merge-orchestrator
```

## PR Comments

Agents post comments explaining their actions:

**Auto-merged:**
```markdown
## ✅ Successfully Merged

**Merge Method:** Squash and merge (automated)
**Risk Level:** low

### Processing Timeline
- **pr-reviewer**: analyzed → low_risk
- **pr-approver**: auto-approved → approved
- **pr-merger**: merged → success

### Actions Taken
- ✅ All status checks passed
- ✅ Auto-approved (infrastructure-only)
- ✅ Squashed to main

**Total time:** 3 minutes

---
🤖 Merged by pr-merge-orchestrator
```

**Auto-fix applied:**
```markdown
## 🔧 Auto-Fix Applied

**Status:** ✅ Successfully fixed

### Actions Taken
- ✅ Rebased on main (3 commits behind)
- ✅ Applied code formatting (Spotless)
- ✅ Fixed test timeouts

### CI Status
- ✅ pr-validation: passing
- ✅ ai-code-review: passing

**Next Step:** Ready for CODEOWNERS approval

---
🤖 Generated by pr-fixer agent • Time: 8 minutes
```

**Needs human review:**
```markdown
## 🔍 Deep Security Review (Opus)

**Risk Level:** High
**Recommendation:** Review Required

### Security Analysis
- **Vulnerability:** SQL injection risk in UserRepository.java:42
- **Severity:** High

### Breaking Changes
- **API Change:** POST /api/users/{id}/authenticate now requires 'mfaToken'
- **Affected Services:** web-bff, mobile-bff

### Required Actions
1. Fix SQL injection vulnerability
2. Fix unsafe database migration
3. Add unit tests for new auth components
4. Coordinate deployment with BFF teams

**Estimated Fix Time:** 4 hours

---
🤖 Generated by pr-risk-assessor (Opus)
```

## Labels Applied

The system adds labels to track processing:

- `pr-reviewed` - PR analyzed by reviewer agent
- `risk-low` / `risk-medium` / `risk-high` - Risk level
- `auto-merged` - Successfully merged automatically
- `auto-fixed` - Auto-fix applied
- `auto-approved` - Auto-approved by approver agent
- `needs-human-review` - Requires manual review (high risk or unfixable)
- `auto-fix-failed` - Auto-fix attempted but failed
- `merge-failed` - Merge attempted but failed

## Cost Estimates

Based on 113 PRs across 20 repositories:

| Risk Level | PRs | Cost/PR | Total |
|-----------|-----|---------|-------|
| Low (40%) | 45  | $0.005  | $0.23 |
| Medium (45%) | 51 | $0.035  | $1.79 |
| High (15%) | 17 | $0.335  | $5.70 |
| **Total** | **113** | **Avg: $0.068** | **$7.72** |

Well within $20-50 monthly budget.

## Configuration

**Organization level:** `config/pr-merge-policies.yaml`
- Default risk thresholds
- Auto-fix capabilities
- Safety limits (max 50 PRs/run)

**Team level:** `templates/team-configs/{team}/.claude/agents/pr-merge-config.yaml`
- Team-specific overrides
- Auto-approval policies
- Custom risk thresholds

**Repository level:** `{repo}/.claude/agents/pr-merge-config.yaml`
- Repo-specific overrides

## Safety Features

✅ **Sequential processing** - One PR at a time per repo (no race conditions)  
✅ **Backup branches** - Created before risky operations  
✅ **Max PR limit** - Process up to 50 PRs per run  
✅ **Failure threshold** - Pause after 3 consecutive failures  
✅ **Timeout limits** - Max 10 min per fix, 30 min total per PR  
✅ **Human escalation** - High-risk PRs require manual review  
✅ **Audit trail** - All actions logged and commented

## Examples

### Example 1: Process Single Repo

```bash
/pr-merge user-service
```

**Output:**
```
Spawning pr-merge-orchestrator for polybase-poc/user-service...

Orchestrator agent will:
- Discover all open PRs (found: 8)
- Create tracking issue for progress
- Process PRs sequentially (oldest first)
- Review → Fix → Approve → Merge
- Report results

Agent running in background. You'll be notified when complete.
Estimated time: 30-45 minutes for 8 PRs
```

### Example 2: Process Multiple Repos (Parallel)

```bash
/pr-merge user-service,auth-service,order-service
```

**Output:**
```
Spawning 3 orchestrator agents in parallel...

- user-service: 8 PRs
- auth-service: 5 PRs  
- order-service: 12 PRs

Total: 25 PRs across 3 repositories
Estimated time: 1-1.5 hours
Estimated cost: ~$1.70

Agents running in background. Track progress in tracking issues.
```

### Example 3: Dry Run First

```bash
/pr-merge user-service --dry-run
```

**Output:**
```
[DRY RUN] PR Merge Preview: user-service

Found 8 open PRs:

#6: Add JWT validation (created 15 days ago)
  Risk: LOW (2 files, 45 lines, infrastructure)
  Action: Auto-merge
  Cost: $0.005
  
#12: Fix auth bug (created 10 days ago)
  Risk: MEDIUM (8 files, 250 lines, business logic)
  Action: Auto-fix (rebase, linting) → Merge
  Cost: $0.035
  
#25: Database migration (created 5 days ago)
  Risk: HIGH (27 files, 850 lines, security + DB)
  Action: Deep review (Opus) → Human decision
  Cost: $0.335

... (5 more PRs)

Total Cost Estimate: $0.68
Total Time Estimate: 35-40 minutes

Run without --dry-run to execute.
```

## When to Use

✅ **Good use cases:**
- Backlog of accumulated PRs (10-50 PRs)
- After major refactor (many small cleanup PRs)
- Dependency update PRs (dependabot)
- Documentation PRs
- Infrastructure/config updates

❌ **Not recommended for:**
- Complex feature PRs requiring domain knowledge
- PRs with extensive discussion/back-and-forth
- PRs from external contributors (security)
- PRs modifying critical production systems without testing

## Troubleshooting

**"No PRs found":**
- Check repository name is correct
- Verify PRs are actually open (not draft)
- Ensure you have read access to repository

**"Auto-fix failed":**
- PR labeled `auto-fix-failed`
- Check PR comments for specific error
- Likely needs manual intervention (complex conflicts, non-fixable tests)

**"Needs human review":**
- PR labeled `needs-human-review`
- High-risk changes detected (security, breaking changes)
- Review Opus analysis comment for details

**"Permission denied":**
- Ensure `GITHUB_AUTH_TOKEN` is configured
- Verify token has repo write access
- Check you're a CODEOWNER or have approval permissions

## Related Skills

- `/issue-sync` - Sync Claude Code tasks to GitHub Issues
- `/roadmap-sync` - Update GitHub Projects with progress
- `/agent-handoff` - Create handoff for next agent

## Learn More

- Agent definitions: `templates/common/.claude/agents/pr-merge-*.agent.md`
- Configuration: `config/pr-merge-policies.yaml`
- Team configs: `templates/team-configs/{team}/.claude/agents/`
- Documentation: `docs/PR_MERGE_WORKFLOW.md`
