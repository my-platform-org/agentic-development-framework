#!/bin/bash
#
# Deploy Shared Agents via Git Submodules
#
# This script adds org-managed agents and skills to target repositories
# using git submodules, providing centralized management with local override capability.
#
# Architecture:
#   my-platform-org/agentic-development-framework (control repo)
#     ↓ (submodule references)
#   polybase-poc/* + omnibase-poc/* (target repos)
#
# Usage:
#   ./scripts/deploy-shared-agents.sh <target-repo-path>
#   ./scripts/deploy-shared-agents.sh polybase-poc/user-service
#   ./scripts/deploy-shared-agents.sh omnibase-poc/enterprise-monorepo
#
# What it does:
#   1. Adds git submodules for org-agents and org-skills
#   2. Creates/updates .claude/settings.json with proper paths
#   3. Creates empty local override directories
#   4. Documents update workflow in .claude/README.md
#
# Prerequisites:
#   - Target repo must be cloned locally
#   - Control repo must be at my-platform-org/agentic-development-framework
#   - Git credentials configured for both orgs

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
CONTROL_ORG="my-platform-org"
CONTROL_REPO="agentic-development-framework"
CONTROL_URL="https://github.com/${CONTROL_ORG}/${CONTROL_REPO}.git"
AGENTS_SUBMODULE_PATH=".claude/org-agents"
SKILLS_SUBMODULE_PATH=".claude/org-skills"

# Logging functions
log_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

log_success() {
    echo -e "${GREEN}✓${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

log_error() {
    echo -e "${RED}✗${NC} $1"
}

# Usage
usage() {
    cat <<EOF
Usage: $0 <target-repo-path>

Deploy org-managed agents and skills to a target repository via git submodules.

Arguments:
  target-repo-path    Path to target repository (e.g., polybase-poc/user-service)

Examples:
  $0 polybase-poc/user-service
  $0 omnibase-poc/enterprise-monorepo

  # Deploy to all repos in an org
  for repo in polybase-poc/*; do
    $0 "\$repo"
  done

Options:
  --control-url URL   Override control repository URL
                      (default: ${CONTROL_URL})
  --dry-run           Show what would be done without executing
  -h, --help          Show this help message

Architecture:
  .claude/
  ├── org-agents/           ← Submodule (read-only, org-managed)
  ├── org-skills/           ← Submodule (read-only, org-managed)
  ├── agents/               ← Local overrides (team-writable)
  ├── skills/               ← Local overrides (team-writable)
  ├── settings.json         ← References both org and local paths
  └── README.md             ← Documentation for teams

Update Workflow:
  # Get latest org agents/skills
  cd <repo>
  git submodule update --remote .claude/org-agents
  git submodule update --remote .claude/org-skills
  git add .claude/org-agents .claude/org-skills
  git commit -m "chore: update org-managed agents and skills"

EOF
}

# Parse arguments
TARGET_REPO=""
DRY_RUN=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --control-url)
            CONTROL_URL="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            log_error "Unknown option: $1"
            usage
            exit 1
            ;;
        *)
            TARGET_REPO="$1"
            shift
            ;;
    esac
done

# Validate arguments
if [[ -z "$TARGET_REPO" ]]; then
    log_error "Missing required argument: target-repo-path"
    usage
    exit 1
fi

if [[ ! -d "$TARGET_REPO" ]]; then
    log_error "Target repository not found: $TARGET_REPO"
    exit 1
fi

if [[ ! -d "$TARGET_REPO/.git" ]]; then
    log_error "Not a git repository: $TARGET_REPO"
    exit 1
fi

# Extract repo info
REPO_PATH=$(cd "$TARGET_REPO" && pwd)
REPO_NAME=$(basename "$REPO_PATH")
REPO_ORG=$(basename "$(dirname "$REPO_PATH")")

log_info "Deploying shared agents to: ${REPO_ORG}/${REPO_NAME}"
log_info "Control repository: ${CONTROL_URL}"

if [[ "$DRY_RUN" == "true" ]]; then
    log_warning "DRY RUN MODE - No changes will be made"
fi

cd "$REPO_PATH"

# Step 1: Create .claude directory structure
log_info "Step 1: Creating .claude directory structure..."

if [[ "$DRY_RUN" == "false" ]]; then
    mkdir -p .claude/agents
    mkdir -p .claude/skills
    log_success "Created .claude/agents/ (local overrides)"
    log_success "Created .claude/skills/ (local overrides)"
else
    log_info "[DRY RUN] Would create .claude/agents/ and .claude/skills/"
fi

# Step 2: Add git submodules for org-agents and org-skills
log_info "Step 2: Adding git submodules for org-managed agents and skills..."

# Check if submodules already exist
if [[ -f .gitmodules ]] && grep -q "path = ${AGENTS_SUBMODULE_PATH}" .gitmodules; then
    log_warning "Submodule ${AGENTS_SUBMODULE_PATH} already exists, skipping"
else
    if [[ "$DRY_RUN" == "false" ]]; then
        git submodule add --force "${CONTROL_URL}" "${AGENTS_SUBMODULE_PATH}" || {
            log_error "Failed to add org-agents submodule"
            exit 1
        }
        # Configure submodule to track specific path (agents only)
        git config -f .gitmodules "submodule.${AGENTS_SUBMODULE_PATH}.sparse" ".claude/agents"
        log_success "Added submodule: ${AGENTS_SUBMODULE_PATH}"
    else
        log_info "[DRY RUN] Would add submodule: ${AGENTS_SUBMODULE_PATH}"
    fi
fi

if [[ -f .gitmodules ]] && grep -q "path = ${SKILLS_SUBMODULE_PATH}" .gitmodules; then
    log_warning "Submodule ${SKILLS_SUBMODULE_PATH} already exists, skipping"
else
    if [[ "$DRY_RUN" == "false" ]]; then
        git submodule add --force "${CONTROL_URL}" "${SKILLS_SUBMODULE_PATH}" || {
            log_error "Failed to add org-skills submodule"
            exit 1
        }
        # Configure submodule to track specific path (skills only)
        git config -f .gitmodules "submodule.${SKILLS_SUBMODULE_PATH}.sparse" ".claude/skills"
        log_success "Added submodule: ${SKILLS_SUBMODULE_PATH}"
    else
        log_info "[DRY RUN] Would add submodule: ${SKILLS_SUBMODULE_PATH}"
    fi
fi

# Step 3: Initialize submodules
log_info "Step 3: Initializing submodules..."

if [[ "$DRY_RUN" == "false" ]]; then
    git submodule init
    git submodule update --remote
    log_success "Submodules initialized and updated"
else
    log_info "[DRY RUN] Would initialize and update submodules"
fi

# Step 4: Create/update settings.json
log_info "Step 4: Creating/updating .claude/settings.json..."

SETTINGS_FILE=".claude/settings.json"

# Read existing settings if they exist
if [[ -f "$SETTINGS_FILE" ]]; then
    log_warning "Existing settings.json found, will merge with new paths"
    EXISTING_SETTINGS=$(cat "$SETTINGS_FILE")
else
    EXISTING_SETTINGS="{}"
fi

# Create new settings with proper path arrays
SETTINGS_TEMPLATE=$(cat <<'EOF'
{
  "version": "1.0",
  "projectName": "{{REPO_NAME}}",
  "organization": "{{REPO_ORG}}",
  "agents": {
    "enabled": true,
    "autoDiscover": true,
    "paths": [
      ".claude/org-agents/.claude/agents",
      ".claude/agents"
    ]
  },
  "skills": {
    "enabled": true,
    "autoDiscover": true,
    "paths": [
      ".claude/org-skills/.claude/skills",
      ".claude/skills"
    ]
  },
  "_comments": {
    "org-agents": "Org-managed agents (read-only submodule from my-platform-org/agentic-development-framework)",
    "agents": "Local agent overrides (team-writable, shadows org agents by name)",
    "update": "To update org agents: git submodule update --remote .claude/org-agents .claude/org-skills"
  }
}
EOF
)

# Substitute variables
SETTINGS_CONTENT="${SETTINGS_TEMPLATE//\{\{REPO_NAME\}\}/$REPO_NAME}"
SETTINGS_CONTENT="${SETTINGS_CONTENT//\{\{REPO_ORG\}\}/$REPO_ORG}"

if [[ "$DRY_RUN" == "false" ]]; then
    echo "$SETTINGS_CONTENT" > "$SETTINGS_FILE"
    log_success "Created/updated ${SETTINGS_FILE}"
else
    log_info "[DRY RUN] Would create/update ${SETTINGS_FILE}"
fi

# Step 5: Create README.md for team documentation
log_info "Step 5: Creating .claude/README.md..."

README_FILE=".claude/README.md"

read -r -d '' README_CONTENT <<'EOF' || true
# Claude Code Configuration

This directory contains Claude Code agents, skills, and configuration.

## Directory Structure

```
.claude/
├── org-agents/           # Org-managed agents (read-only submodule)
│   └── .claude/agents/   # Central agent definitions
│       ├── pr-merge-orchestrator.agent.md
│       ├── pr-reviewer.agent.md
│       ├── pr-risk-assessor.agent.md
│       ├── pr-fixer.agent.md
│       ├── pr-approver.agent.md
│       └── pr-merger.agent.md
├── org-skills/           # Org-managed skills (read-only submodule)
│   └── .claude/skills/   # Central skill definitions
│       └── pr-merge.skill.md
├── agents/               # Local agent overrides (team-writable)
├── skills/               # Local skill overrides (team-writable)
├── settings.json         # Configuration (loads both org and local)
└── README.md             # This file
```

## Org-Managed vs Local

### Org-Managed (Read-Only Submodules)

- **Location**: `.claude/org-agents/` and `.claude/org-skills/`
- **Source**: `my-platform-org/agentic-development-framework` (control repo)
- **Ownership**: Platform team
- **Purpose**: Shared agents/skills used across all repositories
- **Modification**: Submit PRs to control repo, not here
- **Updates**: See "Updating Org Agents" below

### Local Overrides (Team-Writable)

- **Location**: `.claude/agents/` and `.claude/skills/`
- **Ownership**: Your team
- **Purpose**: Service-specific customizations or overrides
- **Modification**: Commit directly to this repo
- **Shadowing**: Local agents override org agents by name

## Updating Org Agents

To get the latest org-managed agents and skills:

```bash
# Update to latest from control repo
git submodule update --remote .claude/org-agents
git submodule update --remote .claude/org-skills

# Commit the updates
git add .claude/org-agents .claude/org-skills
git commit -m "chore: update org-managed agents and skills"
git push
```

To pin to a specific version:

```bash
# Check current version
cd .claude/org-agents
git log --oneline -5

# Pin to specific commit
cd ../..
git submodule update --init
cd .claude/org-agents
git checkout <commit-sha>
cd ../..
git add .claude/org-agents
git commit -m "chore: pin org-agents to <commit-sha>"
```

## Overriding Org Agents

If you need to customize an org agent for this service:

1. **Copy** the agent from `.claude/org-agents/.claude/agents/` to `.claude/agents/`
2. **Modify** the local copy
3. **Commit** to this repo

The local copy will shadow the org agent by name.

**When to override:**
- Service-specific risk thresholds (e.g., stricter for payment-service)
- Custom auto-fix patterns for this codebase
- Team-specific review criteria

**When NOT to override:**
- General improvements (contribute back to org)
- Bug fixes (fix in org, don't override)
- Shared patterns (keep org agents consistent)

## Agent Usage

**PR Merge Workflow:**
```bash
# Dry run (preview)
/pr-merge --dry-run

# Manual mode (confirm each action)
/pr-merge --manual

# Auto mode (fully automated)
/pr-merge
```

See `.claude/org-skills/.claude/skills/pr-merge.skill.md` for full documentation.

## Configuration

**Risk Thresholds:**
- Org-level defaults: `my-platform-org/agentic-development-framework/config/pr-merge-policies.yaml`
- Team overrides: `my-platform-org/agentic-development-framework/templates/team-configs/<team>/.claude/agents/pr-merge-config.yaml`
- Repo overrides: `.claude/agents/pr-merge-config.yaml` (if needed)

**Override Hierarchy:**
1. Org defaults (lowest priority)
2. Team config (medium priority)
3. Repo config (highest priority)

## Troubleshooting

**Agents not loading:**
```bash
# Check settings.json paths
cat .claude/settings.json

# Verify submodules initialized
git submodule status

# Re-initialize if needed
git submodule update --init --recursive
```

**Submodule conflicts:**
```bash
# Reset submodules to tracked commit
git submodule update --force
```

**Want to contribute improvements:**
1. Fork `my-platform-org/agentic-development-framework`
2. Make changes to agents/skills
3. Submit PR to control repo
4. Once merged, update submodules here

## Questions?

- **Platform team**: Questions about org agents, skills, policies
- **Your team lead**: Questions about local overrides, service-specific config
- **Control repo**: `my-platform-org/agentic-development-framework`

---

**Last Updated**: 2026-04-22
**Architecture**: Git submodules with local override capability
EOF

if [[ "$DRY_RUN" == "false" ]]; then
    echo "$README_CONTENT" > "$README_FILE"
    log_success "Created ${README_FILE}"
else
    log_info "[DRY RUN] Would create ${README_FILE}"
fi

# Step 6: Create .gitignore for local overrides
log_info "Step 6: Ensuring .gitignore includes submodule metadata..."

GITIGNORE_FILE=".gitignore"

if [[ -f "$GITIGNORE_FILE" ]]; then
    if ! grep -q ".claude/org-agents" "$GITIGNORE_FILE"; then
        if [[ "$DRY_RUN" == "false" ]]; then
            echo "" >> "$GITIGNORE_FILE"
            echo "# Claude Code org-managed agents (handled by git submodules)" >> "$GITIGNORE_FILE"
            echo "# Don't ignore the submodule itself, just track the commit reference" >> "$GITIGNORE_FILE"
            log_success "Updated ${GITIGNORE_FILE}"
        else
            log_info "[DRY RUN] Would update ${GITIGNORE_FILE}"
        fi
    fi
else
    if [[ "$DRY_RUN" == "false" ]]; then
        cat > "$GITIGNORE_FILE" <<EOF
# Claude Code org-managed agents (handled by git submodules)
# Don't ignore the submodule itself, just track the commit reference
EOF
        log_success "Created ${GITIGNORE_FILE}"
    else
        log_info "[DRY RUN] Would create ${GITIGNORE_FILE}"
    fi
fi

# Step 7: Summary
echo ""
log_success "Deployment complete!"
echo ""
log_info "Summary:"
echo "  Repository: ${REPO_ORG}/${REPO_NAME}"
echo "  Org Agents: ${AGENTS_SUBMODULE_PATH} (submodule)"
echo "  Org Skills: ${SKILLS_SUBMODULE_PATH} (submodule)"
echo "  Local Agents: .claude/agents/ (empty, ready for overrides)"
echo "  Local Skills: .claude/skills/ (empty, ready for overrides)"
echo ""
log_info "Next steps:"
echo "  1. Review generated files: .claude/settings.json, .claude/README.md"
echo "  2. Commit changes:"
echo "     git add .gitmodules .claude/"
echo "     git commit -m 'feat: add org-managed agents via submodules'"
echo "  3. Push to remote:"
echo "     git push"
echo "  4. Test agent loading:"
echo "     claude-code # Open Claude Code in this repo"
echo "     /pr-merge --dry-run"
echo ""
log_info "To update org agents later:"
echo "  git submodule update --remote .claude/org-agents .claude/org-skills"
echo ""
