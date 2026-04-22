# Agent Override Pattern

**Purpose:** Guide for teams on when and how to override org-managed agents with local customizations.

---

## Architecture Recap

```
.claude/
├── org-agents/           # Submodule → my-platform-org/agentic-development-framework
│   └── .claude/agents/   # Org-managed agents (read-only)
├── agents/               # Local overrides (team-writable)
├── org-skills/           # Submodule → my-platform-org/agentic-development-framework
│   └── .claude/skills/   # Org-managed skills (read-only)
└── skills/               # Local overrides (team-writable)
```

**Resolution Order:**
1. Check `.claude/agents/` (local) first
2. If not found, check `.claude/org-agents/.claude/agents/` (org)
3. **Name collision**: Local agent shadows org agent

---

## When to Override

### ✅ Valid Reasons to Override

**1. Service-Specific Risk Thresholds**

Example: `payment-service` needs stricter rules than org defaults

```yaml
# .claude/agents/pr-merge-config.yaml (local override)
risk_assessment:
  low_risk_criteria:
    max_files: 2        # Org default: 5
    max_lines: 30       # Org default: 100
  high_risk_triggers:
    any_source_change: true   # Everything is high-risk in payment service
```

**2. Tech-Stack Specific Auto-Fix Patterns**

Example: Legacy codebase with custom linting rules

```markdown
<!-- .claude/agents/pr-fixer.agent.md (local override) -->
## Custom Linting Commands

This service uses legacy checkstyle config:

```bash
# Override: Use legacy linter
mvn checkstyle:check -Dcheckstyle.config.location=config/legacy-checkstyle.xml
```
```

**3. Team-Specific Review Criteria**

Example: Mobile team wants extra accessibility checks

```markdown
<!-- .claude/agents/pr-reviewer.agent.md (local override) -->
## Additional Review Criteria

For mobile apps, also check:
- Screenshot tests included for UI changes
- Accessibility labels on all interactive elements
- Platform-specific pattern adherence (SwiftUI conventions)
```

**4. Gradual Rollout of New Features**

Example: Test new auto-fix capability on pilot service before org rollout

```markdown
<!-- .claude/agents/pr-fixer.agent.md (local override) -->
## Experimental: Auto-Fix Test Flakiness

**Status:** Pilot on user-service only

Enables experimental flaky test detection and retry logic.
If successful, will be promoted to org-level agent.
```

---

### ❌ Invalid Reasons to Override

**1. Bug Fixes**

❌ **Don't override** - Fix the bug in org agent and propagate to all repos

**Instead:**
```bash
# Fork control repo
git clone git@github.com:my-platform-org/agentic-development-framework.git
cd agentic-development-framework

# Fix bug in org agent
vim .claude/agents/pr-fixer.agent.md

# Submit PR
git checkout -b fix/pr-fixer-rebase-bug
git commit -am "fix(pr-fixer): handle detached HEAD during rebase"
git push origin fix/pr-fixer-rebase-bug
gh pr create --title "fix: pr-fixer rebase bug" --body "..."

# After merge, update submodules in all repos
cd polybase-poc/user-service
git submodule update --remote .claude/org-agents
```

**2. General Improvements**

❌ **Don't override** - Contribute back to org for everyone's benefit

Example: You improved pr-reviewer's risk assessment logic
→ Submit PR to control repo, don't keep it local

**3. Preference/Style Changes**

❌ **Don't override** - Consistency across org is more valuable than personal preference

Example: You prefer different PR comment formatting
→ Propose change to org, but don't override locally

**4. Workarounds for Missing Features**

❌ **Don't override** - File feature request or fix in org agent

Example: pr-fixer doesn't handle Gradle multi-module projects
→ Add support to org agent, not local workaround

---

## How to Override

### Step 1: Copy Org Agent to Local

```bash
cd polybase-poc/user-service

# Copy org agent to local override directory
cp .claude/org-agents/.claude/agents/pr-reviewer.agent.md \
   .claude/agents/pr-reviewer.agent.md

# Verify copied
ls -la .claude/agents/
```

### Step 2: Modify Local Copy

```bash
# Edit with your IDE
vim .claude/agents/pr-reviewer.agent.md

# Or use Claude Code
# Make changes to local agent file
```

**Important:** Add header comment documenting override reason:

```markdown
---
name: pr-reviewer
description: Analyzes PR merge readiness and assesses risk
model: sonnet
---

<!-- 
LOCAL OVERRIDE for user-service

Reason: Stricter security requirements for user authentication service
Author: backend-team
Date: 2026-04-22
Org Agent Version: v1.2.0 (2026-04-15)

Changes from org agent:
- Added extra checks for JWT token handling
- Stricter risk assessment for auth-related files
- Custom security vulnerability patterns

Review: Should be re-evaluated quarterly to see if can merge back to org
-->

# PR Reviewer Agent

...
```

### Step 3: Test Override

```bash
# Verify local agent loads (not org agent)
# The local copy should shadow the org agent

# Test with dry run
/pr-merge --dry-run

# Check that your custom logic is applied
# Review the risk assessment output
```

### Step 4: Commit Local Override

```bash
git add .claude/agents/pr-reviewer.agent.md
git commit -m "feat: add stricter PR review rules for user-service

Overrides org pr-reviewer agent to add:
- Extra JWT token validation checks
- Stricter risk assessment for auth paths

Reason: user-service handles authentication tokens and needs
stricter security review than org defaults.

Org Agent Version: v1.2.0"

git push
```

### Step 5: Document in Team README

Update `.claude/README.md` to document the override:

```markdown
## Local Agent Overrides

This repository has the following overrides from org agents:

### pr-reviewer.agent.md
- **Reason**: Stricter security for authentication service
- **Org Version**: v1.2.0 (2026-04-15)
- **Changes**: Extra JWT checks, stricter auth path risk assessment
- **Review**: Quarterly (next: 2026-07-22)
- **Owner**: @backend-team
```

---

## Configuration Overrides (Simpler Alternative)

Instead of overriding entire agents, you can often achieve customization via **configuration files**:

### Option 1: Repo-Level Config (Recommended)

```yaml
# .claude/agents/pr-merge-config.yaml (no agent override needed)
risk_assessment:
  low_risk_criteria:
    max_files: 2
    max_lines: 30
  high_risk_triggers:
    - "src/main/java/**/auth/**"

auto_approval:
  enabled: false  # Disable auto-approval for this critical service
```

**Benefits:**
- ✅ Agent logic unchanged (easier to maintain)
- ✅ Only configuration differs
- ✅ Clearer separation of logic vs policy
- ✅ Easier to merge back to org (just config, not code)

### Option 2: Team-Level Config

If multiple services in your team need same overrides:

```yaml
# templates/team-configs/backend/.claude/agents/pr-merge-config.yaml
# (in control repo, not target repo)

# All backend services get these overrides
risk_assessment:
  high_risk_triggers:
    - "**/security/**"
    - "**/payment/**"
```

Then target repos automatically inherit team config via submodule.

---

## Example: payment-service Override

### Scenario

`payment-service` is critical - needs:
- No auto-approval (always manual review)
- Everything is high-risk by default
- Extra security checks
- No auto-fix (too risky to auto-modify code)

### Solution: Configuration Override (Not Agent Override)

```yaml
# polybase-poc/payment-service/.claude/agents/pr-merge-config.yaml

# Payment service: Maximum security, minimum automation
risk_assessment:
  low_risk_criteria:
    max_files: 1        # Almost nothing is "low risk"
    max_lines: 10
    allowed_paths:
      - "*.md"          # Only docs are low-risk
  high_risk_triggers:
    any_source_change: true  # All code is high-risk

auto_fix:
  enabled: false        # Never auto-fix payment code

auto_approval:
  enabled: false        # Always require human approval

safety_limits:
  max_prs_per_run: 5    # Process fewer at once
```

**No agent override needed** - org agents respect this config.

---

## Example: Experimental Feature Pilot

### Scenario

Want to test experimental flaky test auto-fix on `user-service` before rolling out org-wide.

### Solution: Local Agent Override (Temporary)

```markdown
<!-- .claude/agents/pr-fixer.agent.md (local override in user-service) -->
---
name: pr-fixer
description: Automatically fix common PR issues
model: sonnet
---

<!-- 
LOCAL OVERRIDE: Experimental flaky test detection

Status: PILOT on user-service only
Author: platform-team
Date: 2026-04-22
Org Agent Version: v1.3.0

Adds experimental capability to detect and fix flaky tests by:
- Analyzing test failure patterns
- Adding retries with exponential backoff
- Detecting timing-dependent assertions

If successful after 2 weeks of pilot, will propose for org agent.
Rollback plan: Remove this file, use org agent.
-->

# PR Fixer Agent

## Experimental: Flaky Test Detection

**Status:** 🧪 Experimental - user-service pilot only

Detect flaky tests by analyzing:
- Multiple CI runs with different outcomes
- Timing-sensitive assertions (sleep, timeout)
- Environment-dependent assertions (file paths, timestamps)

Auto-fix strategies:
- Add retries with exponential backoff
- Replace sleep() with await() + condition
- Use relative paths instead of absolute

**Limits:**
- Max 3 flaky tests auto-fixed per PR
- If >3 detected, label `too-many-flaky-tests` and escalate

...rest of agent definition...
```

**After 2-week pilot:**
- If successful → Submit PR to org agent
- If not successful → Delete local override, revert to org agent

---

## Maintenance Checklist

When you have local overrides, review quarterly:

```markdown
## Q2 2026 Agent Override Review (user-service)

- [ ] pr-reviewer.agent.md override
  - [ ] Still needed? (Yes - critical auth service)
  - [ ] Org agent updated since override? (Check v1.2.0 → v1.4.0)
  - [ ] Can we merge our changes back to org? (No - too service-specific)
  - [ ] Update local override with org improvements? (Yes - done)

- [ ] pr-fixer.agent.md experimental pilot
  - [ ] Still needed? (No - experiment concluded)
  - [ ] Was it successful? (Yes - 90% flaky test fix rate)
  - [ ] Proposed to org? (Yes - PR #456 merged)
  - [ ] Action: Delete local override, use org agent
```

---

## Best Practices Summary

**DO:**
- ✅ Override for service-specific requirements (critical services, legacy tech stacks)
- ✅ Document override reason, date, and org version in agent file
- ✅ Prefer configuration overrides over agent logic overrides
- ✅ Use overrides for temporary pilots before org rollout
- ✅ Review overrides quarterly - merge back or delete if no longer needed

**DON'T:**
- ❌ Override for bug fixes (fix in org, propagate to all)
- ❌ Override for general improvements (contribute back)
- ❌ Override for style preferences (consistency > preference)
- ❌ Forget to document why override exists
- ❌ Let overrides become stale (review quarterly)

**Golden Rule:**
> "Override when you must, contribute when you can, configure when possible."

---

## Related Documentation

- **Deployment**: [PHASE_4_IMPLEMENTATION_SUMMARY.md](PHASE_4_IMPLEMENTATION_SUMMARY.md)
- **Quick Start**: [PR_MERGE_QUICK_START.md](PR_MERGE_QUICK_START.md)
- **Agent Definitions**: `templates/common/.claude/agents/pr-*.agent.md`
- **Configuration**: `config/pr-merge-policies.yaml`

---

**Last Updated:** 2026-04-22  
**Version:** 1.0
