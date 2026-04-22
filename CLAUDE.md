# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Repository Purpose

This is the **Agentic Development Framework** - a control/orchestration repository for enterprise-scale multi-repo and monorepo infrastructure. It demonstrates Claude Code integration across 2 GitHub organizations (polybase-poc, omnibase-poc), 20 repositories, 6 teams, and 8 technology stacks.

**Key capabilities:**
- GitHub infrastructure setup (organizations, teams, repositories)
- Service scaffolding with technology-specific templates
- Automated PR generation with dependency resolution
- Documentation system (agents + skills)
- GitHub Projects integration for roadmap tracking
- Agent-to-agent handoff via Issues

## Development Commands

### Infrastructure Setup

```bash
# Set up complete GitHub infrastructure (organizations, teams, repositories)
./scripts/setup-github-infrastructure.sh

# Apply team-specific configurations to repositories
./scripts/apply-team-configs.sh

# Validate PR generation configuration
./scripts/validate-pr-generation.sh
```

### Service Generation

```bash
# Create service in multi-repo organization
./scripts/lib/repo-creation.sh create <org> <service-name> <type> <team>
# Example: ./scripts/lib/repo-creation.sh create polybase-poc user-service java-service backend

# Generate service in monorepo
./scripts/generate-monorepo-service.sh <team> <service-name> <tech-stack>
# Example: ./scripts/generate-monorepo-service.sh backend user-service java

# Populate monorepo with multiple services
./scripts/populate-monorepo.sh
```

### PR Generation

```bash
# Generate historical PRs from YAML definitions
./scripts/generate-pr-history.sh [config-file]

# Monitor PR progress
./scripts/monitor-pr-progress.sh

# Throttled generation (for API rate limits)
./scripts/throttled-pr-generation.sh
```

### Documentation

```bash
# Deploy documentation system to repositories
./scripts/deploy-doc-system.sh

# Automated documentation generation
./scripts/automated-doc-generation.sh
```

### GitHub Integration

```bash
# Create historical GitHub issues (one-time migration)
./scripts/create-historical-issues.sh

# Dry run to preview issues
DRY_RUN=true ./scripts/create-historical-issues.sh

# Create branch protection setup issues across all 20 repositories
./scripts/create-branch-protection-issues.sh

# Dry run to preview branch protection issues
DRY_RUN=true ./scripts/create-branch-protection-issues.sh
```

## Architecture Overview

### Repository Types

This framework manages 9 repository types:

- **java-service**: Spring Boot 3.2 microservices (28 template files)
- **node-service**: TypeScript/Express services (24 template files)
- **react-app**: React 18/Vite applications (22 template files)
- **mobile-ios**: Swift/SwiftUI apps (18 template files)
- **mobile-android**: Kotlin/Jetpack Compose apps (18 template files)
- **database**: PostgreSQL/Liquibase schemas (15 template files)
- **terraform**: Infrastructure as code (20 template files)
- **config**: Configuration repositories (12 template files)
- **monorepo**: Nx/Turborepo unified repositories (45 template files)

### Directory Structure

```
.
├── scripts/              # Orchestration scripts (10,854 LOC)
│   ├── lib/             # Reusable libraries (yaml-parser, template-engine, etc.)
│   └── *.sh             # Main automation scripts (12 scripts)
├── templates/           # Code templates (183 files, 42,465 LOC)
│   ├── common/          # Shared configurations
│   ├── team-configs/    # Team-specific rules (6 teams)
│   └── technology/      # Tech stack templates (8 stacks)
├── config/              # Configuration files
│   ├── repositories.csv # 20 repository definitions
│   ├── teams.csv        # 12 team definitions
│   ├── pr-definitions-*.yaml # PR generation configs (4,132 LOC)
│   └── doc-definitions.yaml  # Documentation targets
├── .claude/             # Claude Code integration
│   ├── agents/          # 6 specialized agents
│   ├── skills/          # 6 reusable skills
│   └── scripts/         # Hook scripts
└── docs/                # Framework documentation
```

### Key Libraries (scripts/lib/)

- **yaml-parser.sh**: Parse YAML PR definitions with multi-line string support
- **template-engine.sh**: Variable substitution and template processing
- **dependency-resolver.sh**: Topological sort for PR ordering
- **timeline-manager.sh**: Simulate historical timelines with backdated commits
- **pr-generator.sh**: Core PR creation logic
- **repo-creation.sh**: Repository scaffolding
- **monorepo-scaffolding.sh**: Monorepo service generation
- **utils.sh**: Common utilities (logging, error handling)
- **validation.sh**: Configuration validation

### Configuration Hierarchy

The framework uses a 4-level configuration hierarchy (later overrides earlier):

1. **Organization**: Global settings, team definitions (`config/*.csv`)
2. **Team**: Team-specific rules and workflows (`templates/team-configs/`)
3. **Project**: PR definitions, dependencies (`config/pr-definitions-*.yaml`)
4. **Repository**: Individual repo overrides (`.claude/settings.json`)

### PR Generation Pipeline

5-stage pipeline for creating historical PRs:

1. **Configuration Loading**: Parse YAML/CSV, validate definitions
2. **Template Processing**: Render templates with variable substitution
3. **Dependency Resolution**: Build DAG, topological sort, detect cycles
4. **Timeline Management**: Backdate commits, simulate review periods
5. **PR Creation & Merge**: Create branches, push, create PR, merge

Supports parallel execution for independent PRs to optimize performance.

## Claude Code Integration

### Skills (User Interface)

Located in `.claude/skills/`:

- `/doc-generate` - Generate comprehensive documentation for repository/organization
- `/doc-update` - Incrementally update existing documentation
- `/doc-check` - Validate documentation freshness
- `/issue-sync` - Sync Claude Code tasks to GitHub Issues
- `/roadmap-sync` - Update GitHub Projects roadmap from work progress
- `/agent-handoff` - Create structured handoff issue for next agent

### Agents (Processing Logic)

Located in `.claude/agents/`:

**Documentation Agents:**
- **doc-architect** (Sonnet 4.5): Orchestrates documentation generation
- **doc-analyzer** (Opus 4.6): Deep code analysis and documentation planning
- **doc-writer** (Sonnet 4.5): Generates professional markdown and Mermaid diagrams

**GitHub Integration Agents:**
- **issue-sync**: Syncs tasks to GitHub Issues automatically
- **roadmap-update**: Updates GitHub Projects based on work progress
- **agent-handoff**: Manages agent-to-agent task handoffs via Issues

### Hooks

Configured in `.claude/settings.json`:

- **SessionStart:resume**: Checks documentation freshness on session start

## Template System

### Variable Substitution

Templates support these variables:

- `{{REPO_NAME}}` - Repository name (e.g., user-service)
- `{{SERVICE_NAME}}` - Pascal case service name (e.g., UserService)
- `{{PACKAGE_NAME}}` - Java package name (e.g., com.example.userservice)
- `{{TEAM}}` - Owning team slug (e.g., backend)
- `{{ORG}}` - GitHub organization (e.g., polybase-poc)
- `{{PORT}}` - Service port number
- `{{DATABASE}}` - Database name
- `{{AUTHOR}}` - PR author
- `{{DATE}}` - Current date

### Case Transformations

- `{{UPPER REPO_NAME}}` → USER-SERVICE
- `{{LOWER REPO_NAME}}` → user-service
- `{{CAMEL REPO_NAME}}` → userService
- `{{PASCAL REPO_NAME}}` → UserService

## Team Structure

6 enterprise teams with distinct responsibilities:

- **Backend** (5 Java services): Business logic, REST APIs, data persistence
- **BFF** (3 Node.js services): API aggregation, GraphQL gateway, client optimization
- **Frontend** (2 React apps): User interfaces, component library
- **Mobile** (3 apps): iOS (Swift), Android (Kotlin), React Native shared
- **Data Platform** (2 repos): PostgreSQL schemas, Liquibase migrations
- **Platform SRE** (3 repos): Terraform, Kubernetes, monitoring (Grafana, Prometheus)

## Working with This Repository

### Adding New Repository Types

1. Create template directory: `templates/technology/code-generation/<type>/`
2. Add templates with `{{VARIABLES}}` for substitution
3. Update `scripts/lib/repo-creation.sh` with new type
4. Add type to `config/repositories.csv` specification
5. Document in `templates/technology/code-generation/<type>/README.md`

### Creating PR Definitions

YAML structure in `config/pr-definitions-*.yaml`:

```yaml
prs:
  - id: "BACKEND-001"
    title: "Add health check endpoint"
    description: "Implement /health endpoint"
    repository: "user-service"
    author: "Backend Team"
    labels: ["enhancement", "backend"]
    target_date: "2025-08-15"
    review_time_hours: 4
    depends_on: ["INFRA-001"]  # Optional dependencies
    files:
      - path: "src/main/java/.../HealthController.java"
        template: "java-service/HealthController.java"
```

### Extending Claude Code Agents

To add new agents:

1. Create `.claude/agents/<name>.agent.md` with frontmatter:
   ```markdown
   ---
   name: my-agent
   description: What this agent does
   model: sonnet
   ---
   # Agent instructions here
   ```

2. Enable in `.claude/settings.json`:
   ```json
   {
     "agents": {
       "enabled": true,
       "autoDiscover": true,
       "paths": [".claude/agents"]
     }
   }
   ```

3. Optionally create skill to invoke agent

### Testing Changes

```bash
# Test YAML parser
./scripts/lib/test-yaml-parser.sh

# Test template engine
./scripts/lib/test-template-engine.sh

# Test timeline manager
./scripts/lib/test-timeline-manager.sh

# Validate all configurations
./scripts/validate-pr-generation.sh

# Dry run PR generation
DRY_RUN=true ./scripts/generate-pr-history.sh
```

## Environment Configuration

Required environment variables (see `.env.template`):

```bash
# GitHub authentication
GITHUB_AUTH_TOKEN=ghp_your_token_here
ORG_ADMIN_PAT=ghp_your_org_admin_token_here

# Organizations
MONOREPO_ORG=omnibase-poc
MULTIREPO_ORG=polybase-poc

# Optional paths
SRE_TOOLS=/path/to/sre-tools
```

Load with:
```bash
source .envrc  # Or use direnv
```

## Common Patterns

### Multi-Repo vs Monorepo

**Multi-Repo (polybase-poc):**
- 19 independent repositories
- Service-specific CI/CD
- Team autonomy and isolation
- Independent deployment cycles
- Use for: Microservices, team independence

**Monorepo (omnibase-poc):**
- Single unified repository
- Shared tooling (Nx/Turborepo)
- Coordinated releases
- Cross-team code sharing
- Use for: Unified platform, shared libraries

### Dependency Management

PRs can depend on other PRs using `depends_on` field. The dependency resolver:
1. Builds directed acyclic graph (DAG)
2. Detects cycles (errors if found)
3. Performs topological sort
4. Creates PRs in correct order
5. Enables parallel execution for independent PRs

### Timeline Simulation

Commits can be backdated to simulate historical evolution:

```bash
GIT_AUTHOR_DATE="2025-08-15T10:00:00" \
GIT_COMMITTER_DATE="2025-08-15T10:00:00" \
git commit -m "feat: add feature"
```

This is used by `scripts/lib/timeline-manager.sh` to create realistic project history.

## Branch Protection and Code Review

The framework implements enterprise-grade branch protection with AI-assisted code review. See [docs/BRANCH_PROTECTION_GUIDE.md](docs/BRANCH_PROTECTION_GUIDE.md) for comprehensive documentation.

## Agent-Based PR Merging (Phase 4)

**Status:** ✅ Ready for deployment

The framework includes an intelligent agent-based system for automatically reviewing, fixing, and merging pull requests. Key features:

- **6 specialized agents**: Orchestrator, reviewer, risk assessor, fixer, approver, merger
- **Risk-based routing**: Low (40%), medium (45%), high (15%) with appropriate handling
- **Auto-fix capabilities**: Rebase, linting, conflict resolution, test fixes
- **Cost-optimized**: ~$0.068 per PR average, $7.72 for 113 PRs
- **Git submodules deployment**: Centralized management with local override capability

**Deployment Architecture:**
```
my-platform-org/agentic-development-framework (control repo)
    ↓ (git submodules)
polybase-poc/* + omnibase-poc/* (target repos)
    ├── .claude/org-agents/ (read-only submodule)
    ├── .claude/org-skills/ (read-only submodule)
    ├── .claude/agents/ (local overrides)
    └── .claude/skills/ (local overrides)
```

**Key Documentation:**
- [PHASE_4_DEPLOYMENT_GUIDE.md](docs/PHASE_4_DEPLOYMENT_GUIDE.md) - Step-by-step deployment
- [PHASE_4_IMPLEMENTATION_SUMMARY.md](docs/PHASE_4_IMPLEMENTATION_SUMMARY.md) - Technical details
- [PR_MERGE_QUICK_START.md](docs/PR_MERGE_QUICK_START.md) - 5-minute quick start
- [AGENT_OVERRIDE_PATTERN.md](docs/AGENT_OVERRIDE_PATTERN.md) - Override guidelines

**Deployment:**
```bash
# Move control repo to shared org
git remote set-url origin git@github.com:my-platform-org/agentic-development-framework.git
git push -u origin main

# Deploy to target repos
./scripts/deploy-shared-agents.sh polybase-poc/user-service

# Test
cd polybase-poc/user-service
/pr-merge --dry-run
```

### Protected Branches

**Most repositories** use `main` as the protected default branch:
- Requires 1+ CODEOWNERS approval
- Squash merge only (no merge commits)
- All status checks must pass (`pr-validation`, `ai-code-review`)
- No force pushes or deletions
- No direct commits allowed

**Platform/SRE repositories** (terraform, grafana, prometheus) use `production` as the protected default branch with the same restrictions.

### AI Butler Bots

Each team has a specialized AI code review bot with distinct persona:

- **Alfred** (Backend Team) - Formal, security-conscious. Focus: API design, database transactions, SQL injection prevention, OpenAPI docs
- **Jenkins** (Frontend Team) - Detail-oriented, accessibility-focused. Focus: WCAG AA compliance, performance (bundle size, render cycles), responsive design
- **Jeeves** (BFF Team) - Wise, strategic. Focus: GraphQL schema design, API aggregation, caching strategies, rate limiting, downstream resilience
- **Wadsworth** (Mobile Team) - Platform-savvy, performance-conscious. Focus: SwiftUI/Jetpack Compose patterns, offline capability, battery/memory usage
- **Carson** (Data Platform Team) - Precise, data-integrity focused. Focus: Schema design, migration safety, backwards compatibility, query performance
- **Benson** (Platform/SRE Team) - Reliability-focused, security-hardened. Focus: Infrastructure security (IAM, network policies), cost optimization, monitoring coverage

Bots automatically review PRs via GitHub Actions + Claude API. Cost: ~$0.014/PR, budget $20-50/month.

### Branch Naming Rules

**Standard repositories:**
- `feature/<service>/<description>` - New features
- `fix/<issue>/<description>` - Bug fixes
- `chore/<description>` - Maintenance tasks
- `docs/<description>` - Documentation updates

**prometheus-alerts and grafana-dashboards repositories:**
- **Must** use team-prefix format: `<team-slug>/<description>`
- Examples: `backend/high_latency_alert`, `frontend/dashboard_update`
- Valid team slugs: backend, frontend, bff, mobile, data-platform, platform-sre

### CODEOWNERS Configuration

Three templates available in `templates/common/.github/`:
- **single-team.template** - For repos owned by one team (most repos)
- **platform-sre.template** - For Platform/SRE repos with team-specific alert/dashboard paths
- **monorepo.template** - For enterprise-monorepo with path-based ownership

See [Branch Protection Guide](docs/BRANCH_PROTECTION_GUIDE.md) for implementation details, workflow templates, and cost management.

## Documentation Standards

When generating documentation via agents:

**Required files:**
- `README.md`: Project overview, quick start
- `docs/ARCHITECTURE.md`: System design, components
- `docs/SETUP.md`: Development environment setup

**Diagrams:**
- Use Mermaid syntax (renders natively on GitHub)
- Include architecture overview for all services
- Add sequence diagrams for complex flows
- Include ERD for data models

**Style:**
- Professional, actionable content
- Focus on "why" not just "what"
- Include code examples
- Validate all links

## Important Notes

- **Never skip git hooks** with `--no-verify` unless explicitly requested
- **Prefer specific file adds** over `git add -A` to avoid committing secrets
- **Always validate** configurations before running generation scripts
- **Use dry run mode** for testing: `DRY_RUN=true ./script.sh`
- **Check rate limits** when creating many PRs: use `throttled-pr-generation.sh`
- **Respect dependencies** in PR generation - dependency resolver handles ordering
- **Backdate commits carefully** - only works before push, requires timeline manager

## Related Documentation

- **[README.md](README.md)**: Project overview and results
- **[QUICK_START.md](QUICK_START.md)**: 5-minute setup guide
- **[docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)**: Detailed system architecture
- **[docs/SETUP.md](docs/SETUP.md)**: Complete setup instructions
- **[docs/GITHUB_INTEGRATION.md](docs/GITHUB_INTEGRATION.md)**: GitHub Projects integration
- **[docs/AGENT_HANDOFF.md](docs/AGENT_HANDOFF.md)**: Agent collaboration patterns
- **[scripts/lib/README.md](scripts/lib/README.md)**: Library script documentation
