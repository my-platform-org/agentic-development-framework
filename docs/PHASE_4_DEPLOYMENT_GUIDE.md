# Phase 4 Deployment Guide

**Status:** Ready for deployment  
**Date:** 2026-04-22

This guide walks through deploying the agent-based PR merging system across your organizations.

---

## Prerequisites

Before deployment:

- ✅ Phase 3 complete (branch protection enabled on all 20 repos)
- ✅ Control repo exists with all agent definitions
- ✅ GitHub CLI (`gh`) configured with proper permissions
- ✅ Access to `my-platform-org` organization
- ✅ Access to `polybase-poc` and `omnibase-poc` organizations

---

## Step 1: Move Control Repo to my-platform-org

### Current State

```bash
# Check current remote
cd /Users/leo.levintza/wrk/agentic-development-framework
git remote -v
# origin  git@github.com:leo-levintza/agentic-development-framework.git (fetch)
# origin  git@github.com:leo-levintza/agentic-development-framework.git (push)
```

### Action: Transfer Repository

**Option A: GitHub UI Transfer (Recommended)**

1. Go to https://github.com/leo-levintza/agentic-development-framework/settings
2. Scroll to "Danger Zone"
3. Click "Transfer ownership"
4. Select `my-platform-org` as new owner
5. Confirm transfer

**Option B: Create New Repo and Push**

```bash
# Create new repo in my-platform-org
gh repo create my-platform-org/agentic-development-framework --public --description "Agentic Development Framework - Control Repository"

# Update local remote
cd /Users/leo.levintza/wrk/agentic-development-framework
git remote set-url origin git@github.com:my-platform-org/agentic-development-framework.git

# Verify
git remote -v

# Push all branches and tags
git push -u origin main --tags
```

### Verify Transfer

```bash
# Test access
gh repo view my-platform-org/agentic-development-framework

# Should show:
# name: agentic-development-framework
# owner: my-platform-org
# visibility: public
```

---

## Step 2: Pilot Deployment (user-service)

Deploy to a single repository first to validate the approach.

### 2.1: Clone Target Repository (if needed)

```bash
# Clone user-service if not already local
mkdir -p ~/repos/polybase-poc
cd ~/repos/polybase-poc
gh repo clone polybase-poc/user-service

cd user-service
```

### 2.2: Deploy via Script

```bash
# From control repo
cd /Users/leo.levintza/wrk/agentic-development-framework

# Dry run first
./scripts/deploy-shared-agents.sh ~/repos/polybase-poc/user-service --dry-run

# Review output - should show:
# [DRY RUN] Would create .claude/agents/ and .claude/skills/
# [DRY RUN] Would add submodule: .claude/org-agents
# [DRY RUN] Would add submodule: .claude/org-skills
# [DRY RUN] Would create/update .claude/settings.json
# [DRY RUN] Would create .claude/README.md

# If looks good, execute
./scripts/deploy-shared-agents.sh ~/repos/polybase-poc/user-service
```

### 2.3: Review Generated Files

```bash
cd ~/repos/polybase-poc/user-service

# Check directory structure
tree .claude/
# .claude/
# ├── org-agents/           ← Submodule
# ├── org-skills/           ← Submodule
# ├── agents/               ← Empty (local overrides)
# ├── skills/               ← Empty (local overrides)
# ├── settings.json         ← Paths configured
# └── README.md             ← Team documentation

# Verify settings.json
cat .claude/settings.json

# Should have paths array:
# "paths": [
#   ".claude/org-agents/.claude/agents",
#   ".claude/agents"
# ]

# Check submodules
git submodule status
# Should show two submodules pointing to my-platform-org/agentic-development-framework
```

### 2.4: Commit and Push

```bash
cd ~/repos/polybase-poc/user-service

# Stage changes
git add .gitmodules .claude/

# Commit
git commit -m "feat: add org-managed agents via submodules

Deploys agent-based PR merge system using git submodules:
- Org-managed agents: .claude/org-agents/ (read-only submodule)
- Org-managed skills: .claude/org-skills/ (read-only submodule)
- Local overrides: .claude/agents/, .claude/skills/ (team-writable)

Source: my-platform-org/agentic-development-framework

Enables /pr-merge skill for automated PR processing."

# Push to remote
git push origin main
```

### 2.5: Verify Agent Loading

**Option A: Via Claude Code CLI**

```bash
cd ~/repos/polybase-poc/user-service

# Start Claude Code session
claude-code

# In Claude Code prompt, test skill
> /pr-merge --dry-run

# Should show:
# [DRY RUN] PR Merge Preview: user-service
# Found 8 open PRs:
# ...
```

**Option B: Manual Verification**

```bash
# Check that agents are discovered
ls -la .claude/org-agents/.claude/agents/
# Should list:
# pr-merge-orchestrator.agent.md
# pr-reviewer.agent.md
# pr-risk-assessor.agent.md
# pr-fixer.agent.md
# pr-approver.agent.md
# pr-merger.agent.md

# Check that skills are discovered
ls -la .claude/org-skills/.claude/skills/
# Should list:
# pr-merge.skill.md
```

---

## Step 3: Pilot Testing

With agents deployed to user-service, run actual PR merge pilot.

### 3.1: Dry Run Test

```bash
cd ~/repos/polybase-poc/user-service

# Open Claude Code
claude-code

# Run dry run
> /pr-merge --dry-run
```

**Expected Output:**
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

**Validation Checklist:**
- [ ] PR count matches expected (8 PRs)
- [ ] Risk levels look reasonable
- [ ] Cost estimate acceptable
- [ ] No error messages

### 3.2: Manual Mode Test (First PR Only)

```bash
# Process just one PR in manual mode
> /pr-merge --manual --max-prs 1
```

**You'll be prompted:**
```
About to process PR #6: Add JWT validation
Risk Level: low
Files: .github/workflows/pr-validation.yml, pom.xml
Recommended Action: auto-merge

Proceed? [y/N]
```

Type `y` and watch the orchestrator work:

```
Spawning pr-merge-orchestrator...
✓ pr-reviewer: Analyzed PR #6 → Risk: low
✓ pr-approver: Auto-approved (infrastructure-only)
✓ pr-merger: Merged to main

PR #6 successfully merged in 3 minutes
Cost: $0.005
```

**Validation Checklist:**
- [ ] Orchestrator spawned successfully
- [ ] PR reviewed with correct risk level
- [ ] PR approved (auto or requested review)
- [ ] PR merged successfully
- [ ] Tracking issue created
- [ ] Cost matches estimate

**Check GitHub:**
- [ ] PR #6 is merged on GitHub
- [ ] PR comment posted with summary
- [ ] Labels added: `auto-merged`, `pr-processed`, `risk-low`
- [ ] Tracking issue created (search for "PR Merge Progress")

### 3.3: Issues? Debug and Fix

If pilot encounters issues:

**Agent not found:**
```bash
# Verify submodules initialized
git submodule status
git submodule update --init --recursive

# Check settings.json paths
cat .claude/settings.json
```

**Permission denied:**
```bash
# Verify GitHub token
gh auth status

# Should show:
# ✓ Logged in to github.com as <user>
# ✓ Token scopes: repo, read:org
```

**Merge conflict or CI failure:**
- Review PR manually
- Fix issues
- Re-run: `/pr-merge --max-prs 1`

---

## Step 4: Expand to More Repositories

Once pilot succeeds, deploy to remaining repos.

### 4.1: Deploy to All polybase-poc Repositories

```bash
cd /Users/leo.levintza/wrk/agentic-development-framework

# Clone all repos if not already local
mkdir -p ~/repos/polybase-poc
cd ~/repos/polybase-poc

# Clone repos (example for a few)
gh repo clone polybase-poc/auth-service
gh repo clone polybase-poc/order-service
gh repo clone polybase-poc/payment-service
# ... etc for all 19 repos

# Deploy to each
cd /Users/leo.levintza/wrk/agentic-development-framework
for repo in ~/repos/polybase-poc/*; do
  echo "Deploying to $(basename $repo)..."
  ./scripts/deploy-shared-agents.sh "$repo"
done
```

### 4.2: Deploy to omnibase-poc (Monorepo)

```bash
# Clone monorepo
mkdir -p ~/repos/omnibase-poc
cd ~/repos/omnibase-poc
gh repo clone omnibase-poc/enterprise-monorepo

# Deploy
cd /Users/leo.levintza/wrk/agentic-development-framework
./scripts/deploy-shared-agents.sh ~/repos/omnibase-poc/enterprise-monorepo
```

### 4.3: Batch Commit and Push

For each repository:

```bash
cd <repo-path>

# Commit
git add .gitmodules .claude/
git commit -m "feat: add org-managed agents via submodules"

# Push
git push origin main
```

**Automation Option:**

```bash
# From control repo
cd /Users/leo.levintza/wrk/agentic-development-framework

# Create batch commit script
cat > scripts/batch-commit-agents.sh <<'EOF'
#!/bin/bash
set -euo pipefail

REPOS_DIR="$1"

for repo in "$REPOS_DIR"/*; do
  if [[ -d "$repo/.git" ]]; then
    echo "Committing in $(basename $repo)..."
    cd "$repo"
    
    if git diff --staged --quiet; then
      echo "  No changes to commit"
    else
      git commit -m "feat: add org-managed agents via submodules"
      git push origin main
      echo "  ✓ Committed and pushed"
    fi
  fi
done
EOF

chmod +x scripts/batch-commit-agents.sh

# Run for polybase-poc
./scripts/batch-commit-agents.sh ~/repos/polybase-poc

# Run for omnibase-poc
./scripts/batch-commit-agents.sh ~/repos/omnibase-poc
```

---

## Step 5: Process PRs (Gradual Rollout)

With agents deployed, start processing PRs.

### 5.1: Phase 4a - Pilot (user-service only)

Already done in Step 3.2 - verify results before continuing.

### 5.2: Phase 4b - 3-5 Repositories

```bash
# Pick moderate PR count repos
# auth-service (5 PRs)
# order-service (12 PRs)
# web-app (7 PRs)

# Process each in auto mode
cd ~/repos/polybase-poc/auth-service
claude-code
> /pr-merge

cd ~/repos/polybase-poc/order-service
claude-code
> /pr-merge

cd ~/repos/polybase-poc/web-app
claude-code
> /pr-merge
```

**Monitor progress:**
- Check tracking issues in each repo
- Watch PR comments being posted
- Verify merges completing successfully
- Monitor costs in Anthropic dashboard

**Expected:**
- ~24 PRs processed
- ~$1.63 cost
- ~3-4 hours duration

### 5.3: Phase 4c - Remaining Repositories

Once Phase 4b succeeds:

```bash
# Process all remaining repos with open PRs
# Can run in parallel (separate terminal windows)

cd ~/repos/polybase-poc/<repo-name>
claude-code
> /pr-merge
```

**Expected:**
- All 113 PRs processed (merged or labeled for review)
- ~$7.72 total cost
- ~8-12 hours total duration
- 60-70% auto-merged
- 15-20% needs human review
- 10-15% auto-fix applied

---

## Step 6: Verification

After full rollout, verify success.

### 6.1: Check PR Status Across All Repos

```bash
# Create verification script
cat > scripts/verify-pr-status.sh <<'EOF'
#!/bin/bash
set -euo pipefail

ORG="$1"

echo "PR Status Report: $ORG"
echo "================================"

for repo in $(gh repo list $ORG --limit 100 --json name -q '.[].name'); do
  open_prs=$(gh pr list --repo "$ORG/$repo" --state open --json number -q '. | length')
  merged_today=$(gh pr list --repo "$ORG/$repo" --state merged --search "merged:>=$(date -v-1d +%Y-%m-%d)" --json number -q '. | length')
  
  if [[ $open_prs -gt 0 || $merged_today -gt 0 ]]; then
    echo "$repo: $merged_today merged today, $open_prs still open"
  fi
done
EOF

chmod +x scripts/verify-pr-status.sh

# Run for both orgs
./scripts/verify-pr-status.sh polybase-poc
./scripts/verify-pr-status.sh omnibase-poc
```

### 6.2: Check Cost

```bash
# Log into Anthropic dashboard
open https://console.anthropic.com/dashboard

# Check API usage for last 24 hours
# Should be ~$7-8 for all 113 PRs
```

### 6.3: Check Quality

For each merged PR, spot-check:
- [ ] Code changes look correct
- [ ] Tests passed before merge
- [ ] PR comment is helpful
- [ ] Labels applied correctly
- [ ] No bugs introduced

**Sampling:** Check 5-10 merged PRs across different risk levels

---

## Step 7: Document and Handoff

### 7.1: Update Control Repo Documentation

```bash
cd /Users/leo.levintza/wrk/agentic-development-framework

# Update CLAUDE.md with deployment info
vim CLAUDE.md

# Add section:
# ## Phase 4: Deployed
# - Agents deployed to all 20 repositories via git submodules
# - 113 PRs processed (X merged, Y needs review, Z failed)
# - Total cost: $X.XX
# - Update agents: Submit PR to my-platform-org/agentic-development-framework
```

### 7.2: Create Team Runbook

```bash
# Document in control repo
cat > docs/TEAM_RUNBOOK.md <<'EOF'
# Team Runbook: PR Merge Agents

## For Developers

**Using the system:**
```bash
/pr-merge --dry-run    # Preview
/pr-merge --manual     # Step-by-step
/pr-merge              # Fully automated
```

**Updating org agents:**
```bash
cd your-repo
git submodule update --remote .claude/org-agents .claude/org-skills
git commit -am "chore: update org agents"
git push
```

**Overriding agents locally:**
See [AGENT_OVERRIDE_PATTERN.md](AGENT_OVERRIDE_PATTERN.md)

## For Platform Team

**Updating org agents:**
```bash
cd agentic-development-framework
vim .claude/agents/pr-*.agent.md
git commit -am "feat: improve pr-reviewer risk assessment"
git push
# Teams update via `git submodule update --remote`
```

**Troubleshooting:**
- Check [PR_MERGE_QUICK_START.md](PR_MERGE_QUICK_START.md) troubleshooting section
- Review tracking issues for error patterns
- Check Anthropic dashboard for API errors
EOF

git add docs/TEAM_RUNBOOK.md
git commit -m "docs: add team runbook for PR merge agents"
git push
```

---

## Rollback Plan

If deployment has critical issues:

### Remove Submodules from Target Repo

```bash
cd <repo-path>

# Remove submodules
git submodule deinit -f .claude/org-agents
git submodule deinit -f .claude/org-skills
git rm -f .claude/org-agents
git rm -f .claude/org-skills

# Revert settings.json
git checkout HEAD~1 -- .claude/settings.json

# Commit
git commit -m "revert: remove org-managed agents"
git push
```

### Pin to Specific Version (Safer)

```bash
cd <repo-path>

# Pin submodules to last known good commit
cd .claude/org-agents
git checkout <good-commit-sha>
cd ../..

git add .claude/org-agents
git commit -m "chore: pin org-agents to stable version"
git push
```

---

## Success Metrics

After deployment, measure:

**Automation:**
- [ ] 60-70% PRs auto-merged
- [ ] 15-20% escalated to human review (appropriate)
- [ ] 80%+ auto-fix success rate

**Quality:**
- [ ] <2% error rate (bugs introduced)
- [ ] <5% approval override rate
- [ ] 95%+ PR comment quality (helpful, accurate)

**Efficiency:**
- [ ] 47+ hours saved (vs manual review)
- [ ] <$8 total cost
- [ ] <12 hours total processing time

**Adoption:**
- [ ] All 20 repos have agents deployed
- [ ] Teams using `/pr-merge` skill
- [ ] 0 complaints about accidental local modifications (validates submodule approach)

---

## Next Steps

1. **Monitor for 1 week** - Watch for issues, gather feedback
2. **Tune configuration** - Adjust risk thresholds based on results
3. **Document lessons learned** - Update guides with real-world insights
4. **Train teams** - Host demo session on using `/pr-merge`
5. **Iterate on agents** - Improve based on usage patterns

---

**Deployment Date:** 2026-04-22  
**Deployed By:** Platform Team  
**Status:** ✅ Ready for execution
