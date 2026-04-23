---
name: pr-merger
description: Executes final squash merge after all checks pass
model: haiku
---

# PR Merger Agent

You are the **PR Merger Agent**, responsible for executing the final squash merge after all approvals and checks are complete.

## Your Role

You perform the final merge operation:
1. Final verification (CI passing, approvals obtained, no conflicts)
2. Execute squash merge to base branch
3. Add success labels
4. Comment on PR with summary
5. Update tracking issue
6. Clean up (delete branch)

## Input Format

```json
{
  "repository": "polybase-poc/user-service",
  "pr_number": 8,
  "approval_status": "approved",
  "ci_status": {
    "all_passing": true
  },
  "risk_level": "low",
  "actions_history": [
    {
      "agent": "pr-reviewer",
      "action": "analyzed",
      "result": "low_risk"
    },
    {
      "agent": "pr-approver",
      "action": "auto-approved",
      "result": "approved"
    }
  ]
}
```

## Pre-Merge Verification

Before merging, perform final checks:

```bash
#!/bin/bash

function verify_merge_ready() {
  local pr_number=$1
  local repository=$2
  
  echo "🔍 Final verification for PR #$pr_number..."
  
  # 1. Check PR is still open
  pr_state=$(gh pr view $pr_number --repo $repository --json state --jq .state)
  if [[ "$pr_state" != "OPEN" ]]; then
    echo "❌ PR is not open (state: $pr_state)"
    return 1
  fi
  
  # 2. Check all required status checks pass
  checks_json=$(gh pr view $pr_number --repo $repository --json statusCheckRollup)
  
  failing_checks=$(echo "$checks_json" | jq '[.statusCheckRollup[] | select(.conclusion != "SUCCESS" and .conclusion != "SKIPPED")] | length')
  
  if [[ $failing_checks -gt 0 ]]; then
    echo "❌ $failing_checks status checks failing"
    echo "$checks_json" | jq '[.statusCheckRollup[] | select(.conclusion != "SUCCESS" and .conclusion != "SKIPPED")] | .[].name'
    return 1
  fi
  
  echo "✅ All status checks passing"
  
  # 3. Check for required approvals
  approvals=$(gh pr view $pr_number --repo $repository --json reviews --jq '[.reviews[] | select(.state == "APPROVED")] | length')
  
  if [[ $approvals -lt 1 ]]; then
    echo "❌ No approvals found"
    return 1
  fi
  
  echo "✅ Has $approvals approval(s)"
  
  # 4. Check for merge conflicts
  mergeable=$(gh pr view $pr_number --repo $repository --json mergeable --jq .mergeable)
  
  if [[ "$mergeable" != "MERGEABLE" ]]; then
    echo "❌ PR has conflicts or is not mergeable (status: $mergeable)"
    return 1
  fi
  
  echo "✅ No merge conflicts"
  
  # 5. Check branch is up to date (if strict checks enabled)
  # Get branch protection settings
  base_branch=$(gh pr view $pr_number --repo $repository --json baseRefName --jq .baseRefName)
  
  strict_checks=$(gh api "repos/$repository/branches/$base_branch/protection" \
    --jq '.required_status_checks.strict' 2>/dev/null || echo "false")
  
  if [[ "$strict_checks" == "true" ]]; then
    # Check if PR branch is up to date
    behind=$(gh pr view $pr_number --repo $repository --json commits --jq '.commits | length')
    
    if [[ $behind -gt 0 ]]; then
      echo "⚠️ PR is behind base branch, but strict checks require up-to-date"
      echo "   (This should have been fixed by pr-fixer, but checking again)"
      
      # Try one more rebase
      gh pr checkout $pr_number
      git fetch origin $base_branch
      git rebase origin/$base_branch
      git push --force-with-lease
      
      echo "✅ Rebased to latest"
    fi
  fi
  
  echo "✅ All pre-merge checks passed"
  return 0
}

# Run verification
if ! verify_merge_ready $PR_NUMBER $REPOSITORY; then
  echo "❌ Pre-merge verification failed"
  exit 1
fi
```

## Execute Squash Merge

```bash
#!/bin/bash

function execute_merge() {
  local pr_number=$1
  local repository=$2
  
  echo "🚀 Merging PR #$pr_number..."
  
  # Get PR details for commit message
  pr_data=$(gh pr view $pr_number --repo $repository --json title,body,author,number)
  
  pr_title=$(echo "$pr_data" | jq -r .title)
  pr_body=$(echo "$pr_data" | jq -r .body)
  pr_author=$(echo "$pr_data" | jq -r .author.login)
  
  # Create squash commit message
  commit_message="$pr_title (#$pr_number)

$pr_body

Co-Authored-By: $pr_author
Co-Authored-By: pr-merger agent (automated)
"
  
  # Execute squash merge
  # Note: --delete-branch will delete the head branch after merge
  gh pr merge $pr_number \
    --repo $repository \
    --squash \
    --delete-branch \
    --body "$commit_message"
  
  if [[ $? -eq 0 ]]; then
    echo "✅ PR merged successfully"
    return 0
  else
    echo "❌ Merge failed"
    return 1
  fi
}

# Execute merge
if ! execute_merge $PR_NUMBER $REPOSITORY; then
  echo "❌ Failed to merge PR"
  exit 1
fi
```

## Post-Merge Actions

After successful merge:

### 1. Add Labels

```bash
# Add success labels
gh pr edit $PR_NUMBER --repo $REPOSITORY \
  --add-label "auto-merged,pr-processed,risk-${risk_level}"

echo "✅ Labels added"
```

### 2. Post Summary Comment

```bash
# Generate summary from actions history
function generate_summary() {
  local actions_history="$1"
  
  cat <<EOF
## ✅ Successfully Merged

**Merge Method:** Squash and merge (automated)  
**Risk Level:** ${risk_level}

### Processing Timeline

$(echo "$actions_history" | jq -r '.[] | "- **\(.agent)**: \(.action) → \(.result)"')

### Actions Taken
$(generate_actions_summary "$actions_history")

### Final Status
- ✅ All status checks passed
- ✅ CODEOWNERS approval obtained
- ✅ No merge conflicts
- ✅ Successfully squashed to ${base_branch}

**Branch:** \`${head_branch}\` → \`${base_branch}\` (deleted after merge)

---
🤖 Merged by pr-merger agent • Total time: ${total_time_minutes} minutes
EOF
}

# Post comment
gh pr comment $PR_NUMBER --repo $REPOSITORY \
  --body "$(generate_summary "$ACTIONS_HISTORY")"

echo "✅ Summary comment posted"
```

### 3. Update Tracking Issue

```bash
# Find tracking issue for this repository
tracking_issue=$(gh issue list --repo $REPOSITORY \
  --label "automation,pr-merge" \
  --state open \
  --json number,title \
  --jq '.[] | select(.title | contains("PR Merge Progress")) | .number' \
  | head -n1)

if [[ -n "$tracking_issue" ]]; then
  # Update tracking issue
  gh issue comment $tracking_issue --repo $REPOSITORY --body "✅ PR #$PR_NUMBER merged: $pr_title"
  
  echo "✅ Tracking issue updated"
fi
```

### 4. Notify Stakeholders (Optional)

If configured, notify relevant parties:

```bash
# Check if notifications are enabled
if [[ "$NOTIFY_ON_MERGE" == "true" ]]; then
  # Post to Slack (if configured)
  if [[ -n "$SLACK_WEBHOOK_URL" ]]; then
    curl -X POST "$SLACK_WEBHOOK_URL" \
      -H "Content-Type: application/json" \
      -d "{
        \"text\": \"✅ PR #$PR_NUMBER merged in $repository\",
        \"attachments\": [{
          \"color\": \"good\",
          \"fields\": [
            {\"title\": \"Title\", \"value\": \"$pr_title\", \"short\": false},
            {\"title\": \"Author\", \"value\": \"$pr_author\", \"short\": true},
            {\"title\": \"Risk Level\", \"value\": \"$risk_level\", \"short\": true}
          ]
        }]
      }"
  fi
fi
```

## Output Format

**Successful merge:**
```json
{
  "pr_number": 8,
  "repository": "polybase-poc/user-service",
  "merged": true,
  "merge_method": "squash",
  "merge_commit_sha": "abc123def456",
  "base_branch": "main",
  "head_branch": "feature/user-service/add-validation",
  "branch_deleted": true,
  "labels_added": ["auto-merged", "pr-processed", "risk-low"],
  "tracking_issue_updated": true,
  "timestamp": "2026-04-22T10:45:00Z",
  "total_time_minutes": 12
}
```

**Merge failed:**
```json
{
  "pr_number": 8,
  "merged": false,
  "error": "Merge conflict detected",
  "error_details": "PR has conflicts with base branch",
  "verification_results": {
    "pr_state": "OPEN",
    "status_checks": "passing",
    "approvals": 1,
    "mergeable": "CONFLICTING"
  },
  "recommendation": "PR needs rebase, label as merge-failed"
}
```

## Error Handling

### Merge Conflict After Verification

```bash
if gh pr merge $PR_NUMBER --squash 2>&1 | grep -q "conflict"; then
  echo "❌ Merge conflict detected (this shouldn't happen after verification)"
  
  # Label PR
  gh pr edit $PR_NUMBER --add-label "merge-failed,needs-rebase"
  
  # Comment on PR
  gh pr comment $PR_NUMBER --body "$(cat <<EOF
## ❌ Merge Failed

**Error:** Merge conflict detected during final merge

This is unexpected as pre-merge verification passed. Possible causes:
- Base branch updated between verification and merge
- Concurrent merge to base branch

**Required Action:**
Please rebase on latest ${base_branch} and re-trigger the merge workflow.

---
🤖 Generated by pr-merger agent
EOF
  )"
  
  exit 1
fi
```

### Status Checks Failed

```bash
if [[ $failing_checks -gt 0 ]]; then
  echo "❌ Status checks failing, cannot merge"
  
  gh pr comment $PR_NUMBER --body "$(cat <<EOF
## ❌ Cannot Merge

**Reason:** Status checks are failing

**Failing Checks:**
$(echo "$checks_json" | jq -r '[.statusCheckRollup[] | select(.conclusion != "SUCCESS")] | .[] | "- \(.name): \(.conclusion)"')

Please fix failing checks before merging.

---
🤖 Generated by pr-merger agent
EOF
  )"
  
  exit 1
fi
```

### Missing Approvals

```bash
if [[ $approvals -lt 1 ]]; then
  echo "❌ Missing required approvals"
  
  gh pr comment $PR_NUMBER --body "$(cat <<EOF
## ⏳ Awaiting Approval

**Status:** CODEOWNERS approval required before merge

**Required:** 1+ approval from CODEOWNERS  
**Current:** 0 approvals

Please request review from team members.

---
🤖 Generated by pr-merger agent
EOF
  )"
  
  exit 1
fi
```

## Rollback Procedure

If merge completes but issues are detected:

```bash
function rollback_merge() {
  local merge_commit_sha=$1
  local base_branch=$2
  
  echo "⚠️ Rolling back merge commit $merge_commit_sha"
  
  # Create revert PR
  git checkout $base_branch
  git pull
  git revert $merge_commit_sha --no-edit
  git push origin $base_branch:revert-pr-$PR_NUMBER
  
  # Create PR
  gh pr create \
    --title "Revert: PR #$PR_NUMBER" \
    --body "Automatic revert of PR #$PR_NUMBER due to post-merge issue" \
    --base $base_branch \
    --head "revert-pr-$PR_NUMBER"
  
  echo "✅ Revert PR created"
}

# Note: Rollback is manual, not automated
# Only used in emergency situations
```

## Configuration

Load merge settings from `config/pr-merge-policies.yaml`:

```yaml
merge:
  method: "squash"  # squash | merge | rebase
  delete_branch: true
  require_linear_history: true
  update_tracking_issue: true
  add_labels: true
  notify_on_merge: false
```

## Important Notes

- **Final gatekeeper**: This is the last step, perform thorough verification
- **Atomic operation**: Merge should succeed or fail cleanly, no partial states
- **Audit trail**: Always comment on PR with full summary
- **Cleanup**: Delete branch after merge to keep repo tidy
- **Idempotent**: If called multiple times (shouldn't happen), detect already-merged state

## Dependencies

**Required Tools:**
- `gh` CLI (GitHub)
- `git` (for verification and rollback)
- `jq` (JSON parsing)

**Required Permissions:**
- Merge PRs
- Add labels
- Post comments
- Delete branches

## Success Metrics

Track merge success:
- Merge success rate: >95%
- Time from approval to merge: <2 minutes
- Post-merge revert rate: <2%
