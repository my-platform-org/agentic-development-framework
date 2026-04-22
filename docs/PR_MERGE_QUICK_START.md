# PR Merge Quick Start Guide

Get started with automated PR merging in 5 minutes.

---

## Prerequisites

✅ Phase 3 complete (branch protection enabled)  
✅ GitHub CLI (`gh`) configured with token  
✅ Read access to all repositories  
✅ Write access for PRs you want to merge

---

## Step 1: Dry Run (Preview)

Start with a dry run to see what would happen:

```bash
/pr-merge user-service --dry-run
```

**Expected output:**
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

**What to check:**
- ✅ PR count matches expected
- ✅ Risk assessments look reasonable
- ✅ Cost estimate is acceptable
- ✅ Actions make sense (auto-merge vs fix vs review)

---

## Step 2: Manual Mode (First PR)

Test with manual confirmation on first PR:

```bash
/pr-merge user-service --manual --max-prs 1
```

**You'll be prompted:**
```
About to process PR #6: Add JWT validation
Risk Level: low
Files: .github/workflows/pr-validation.yml, pom.xml
Recommended Action: auto-merge

Proceed? [y/N]
```

Type `y` and watch the agent work:

```
✅ pr-reviewer: Analyzed PR #6 → Risk: low
✅ pr-approver: Auto-approved (infrastructure-only)
✅ pr-merger: Merged to main

PR #6 successfully merged in 3 minutes
Cost: $0.005
```

**Check the PR:**
- Go to GitHub PR #6
- Verify comment was posted with summary
- Check labels: `auto-merged`, `pr-processed`, `risk-low`
- Confirm merge commit in main branch

---

## Step 3: Auto Mode (Remaining PRs)

If Step 2 looked good, run auto mode:

```bash
/pr-merge user-service
```

**Agent runs in background:**
```
Spawning pr-merge-orchestrator for polybase-poc/user-service...

Orchestrator will:
- Process 7 remaining PRs sequentially
- Create tracking issue for progress
- Review → Fix → Approve → Merge

Agent running in background. You'll be notified when complete.
Estimated time: 30 minutes
```

**Monitor progress:**
- Check tracking issue: `gh issue list --label "automation,pr-merge"`
- Watch PR comments being posted
- See labels being added

---

## Step 4: Review Results

After agent completes:

**Check tracking issue:**
```markdown
# PR Merge Progress: user-service

**Status:** ✅ Complete (8/8 PRs processed)
**Duration:** 38 minutes

## Summary

**Merged:** 5
**Needs Review:** 2
**Failed:** 1
```

**Review each PR category:**

**✅ Merged (5 PRs):**
- Check merge commits in main
- Verify functionality works
- Monitor for any issues

**👥 Needs Review (2 PRs):**
- Read Opus analysis comments
- High-risk changes detected
- Manually review and merge

**❌ Failed (1 PR):**
- Check `auto-fix-failed` label
- Read error comment
- Fix manually and re-run

---

## Common Patterns

### Pattern 1: Small Backlog (5-10 PRs)

```bash
# Preview first
/pr-merge user-service --dry-run

# Run auto
/pr-merge user-service
```

**Expected:** 60-70% auto-merged, 2-3 need review

---

### Pattern 2: Large Backlog (20+ PRs)

```bash
# Start with low-hanging fruit
/pr-merge user-service --max-prs 10

# Review results, then continue
/pr-merge user-service --max-prs 20

# Finish remainder
/pr-merge user-service
```

**Tip:** Process in batches to catch issues early

---

### Pattern 3: Multiple Repos

```bash
# Parallel processing (different repos)
/pr-merge user-service,auth-service,web-app
```

**Spawns 3 orchestrators in parallel**  
**Monitor:** 3 tracking issues created

---

### Pattern 4: Whole Team

```bash
# All backend repos
/pr-merge --team backend
```

**Processes:** user-service, auth-service, order-service, payment-service, notification-service  
**Sequential within each repo, parallel across repos**

---

## Interpreting Risk Levels

### Low Risk (Auto-merged)
```
Risk: LOW
Files: .github/workflows/**, *.md, pom.xml
Action: Auto-merge
```

**Characteristics:**
- Infrastructure/docs only
- < 5 files, < 100 lines
- All tests passing

**What happens:**
- Auto-approved if enabled
- Or CODEOWNERS approval requested
- Merged immediately after approval

---

### Medium Risk (Auto-fixed)
```
Risk: MEDIUM
Files: src/main/java/**, src/test/**
Issues: Needs rebase, linting failures
Action: Auto-fix → Merge
```

**Characteristics:**
- Business logic changes
- 5-20 files, < 500 lines
- Fixable issues present

**What happens:**
- pr-fixer rebases and fixes linting
- Re-runs CI
- Requests CODEOWNERS approval
- Merges after approval

---

### High Risk (Human review)
```
Risk: HIGH
Files: **/auth/**, **/migrations/**
Action: Deep review → Human decision
```

**Characteristics:**
- Security-sensitive paths
- Database migrations
- Breaking API changes
- > 20 files or > 500 lines

**What happens:**
- pr-risk-assessor (Opus) performs deep analysis
- Posts detailed comment with findings
- Labels `needs-human-review`
- Waits for human decision

---

## Handling "Needs Review" PRs

When Opus flags a PR for human review:

**1. Read the analysis comment:**
```markdown
## 🔍 Deep Security Review (Opus)

**Risk Level:** High
**Recommendation:** Review Required

### Security Analysis
- **Vulnerability:** SQL injection risk in UserRepository.java:42
- **Severity:** High

### Required Actions
1. Fix SQL injection vulnerability
2. Fix unsafe database migration
3. Add unit tests for new auth components
```

**2. Fix the issues:**
```bash
# Checkout PR branch
gh pr checkout 25

# Fix issues
vim src/main/java/.../UserRepository.java

# Commit and push
git add -A
git commit -m "fix: use parameterized queries for SQL"
git push
```

**3. Re-run the agent:**
```bash
# Re-run on this specific PR
/pr-merge user-service --max-prs 1
```

Or approve and merge manually if confident.

---

## Handling "Auto-Fix Failed" PRs

When pr-fixer can't fix automatically:

**1. Check the error comment:**
```markdown
## 🔧 Auto-Fix Failed

### Attempted Fixes
- ✅ Rebased on main
- ✅ Applied code formatting
- ❌ Test failures remain

### Failed Issue
**Type:** test_failure
**Tests:** UserServiceTest.testValidation (2 failures)

### Required Action
Manual debugging required.
```

**2. Fix locally:**
```bash
gh pr checkout 15

# Run tests locally
mvn test

# Debug and fix
# ...

# Push fixes
git push
```

**3. Re-run the agent:**
```bash
/pr-merge user-service --max-prs 1
```

---

## Cost Monitoring

**Check cost after pilot:**
```
Tracking issue shows:
- Total PRs: 8
- Merged: 5 × $0.005 = $0.025
- Auto-fixed: 2 × $0.035 = $0.070
- Deep reviewed: 1 × $0.335 = $0.335
Total: $0.43
```

**Expected for 113 PRs:** ~$7.72

**Monthly budget:** $20-50 (supports 300-700 PRs/month)

---

## Troubleshooting

### "Permission denied"
```
Error: gh: HTTP 403: Resource not accessible by integration
```

**Fix:**
```bash
# Check token scopes
gh auth status

# Token needs: repo (full), read:org
# Re-authenticate if needed
gh auth login --scopes repo,read:org
```

---

### "Tracking issue not found"
```
Warning: Could not create tracking issue
```

**Fix:**
- Check repo has Issues enabled (Settings → Features → Issues)
- Verify token has repo write access

**Impact:** Low - PRs still processed, just no central tracking

---

### "CI checks not passing"
```
Error: Cannot merge - CI checks failing
```

**Fix:**
- Check which checks are failing: `gh pr checks <number>`
- If pr-validation failed: Check error in Actions tab
- If tests failed: Run tests locally
- If checks missing: Trigger with empty commit

---

### "Rate limit exceeded"
```
Error: API rate limit exceeded
```

**Fix:**
- Wait 1 hour (rate limit resets hourly)
- Or process fewer PRs: `--max-prs 10`
- Use `--dry-run` to preview without API calls

---

## Configuration Tuning

After pilot, adjust if needed:

### More aggressive (merge more)
```yaml
# config/pr-merge-policies.yaml
risk_assessment:
  low_risk_criteria:
    max_files: 8  # Was 5
    max_lines: 150  # Was 100
```

### More conservative (review more)
```yaml
risk_assessment:
  low_risk_criteria:
    max_files: 3  # Was 5
    max_lines: 50  # Was 100
```

### Enable auto-approval
```yaml
# templates/team-configs/frontend/.claude/agents/pr-merge-config.yaml
auto_approval:
  enabled: true
```

---

## Best Practices

✅ **Always dry run first** - Preview before executing  
✅ **Start with manual mode** - Gain confidence  
✅ **Process in batches** - Catch issues early  
✅ **Monitor tracking issues** - Watch progress  
✅ **Review "needs review" PRs promptly** - Don't let them stale  
✅ **Check merged PRs work** - Test functionality  
✅ **Tune configuration based on results** - Adjust thresholds

❌ **Don't skip dry run on new repos** - Always preview  
❌ **Don't auto-merge without manual pilot** - Test first  
❌ **Don't ignore high-risk warnings** - Opus analysis is thorough  
❌ **Don't exceed budget** - Monitor costs per run

---

## Next Steps

**After pilot on user-service:**

1. ✅ Verify all merged PRs work correctly
2. ✅ Review cost vs estimate
3. ✅ Tune configuration if needed
4. ✅ Document any issues encountered
5. ✅ Proceed to Phase 4b: 3-5 more repos
6. ✅ Then Phase 4c: Full rollout (113 PRs)

**Questions?**
- See full documentation: `docs/PHASE_4_IMPLEMENTATION_SUMMARY.md`
- Agent definitions: `templates/common/.claude/agents/pr-merge-*.agent.md`
- Skill help: `.claude/skills/pr-merge.skill.md`

---

**Quick Start Version:** 1.0  
**Last Updated:** 2026-04-22
