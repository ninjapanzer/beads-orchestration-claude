# Beads Orchestration Toolkit

A Claude Code integration for automated issue tracking and AI-driven development workflows using [beads](https://github.com/ninjapanzer/beads) (`bd`) as the issue tracker.

## Prerequisites

- [Claude Code](https://github.com/anthropics/claude-code) CLI installed and configured
- [beads](https://github.com/ninjapanzer/beads) (`bd`) CLI installed
- Git
- Bash

## File Inventory

```
.claude/
├── agents/
│   └── beads-orchestrator.md    # Opus orchestrator agent definition
├── commands/
│   ├── beads-orchestrate.md     # /beads-orchestrate slash command
│   └── new-project.md           # /new-project slash command
└── scripts/
    ├── project-setup-full.sh    # Full project setup with remote
    ├── project-setup-minimal.sh # Minimal local-only setup
    └── .test/
        ├── project-setup-full.bats    # BATS tests for full setup
        ├── project-setup-minimal.bats # BATS tests for minimal setup
        ├── test_helper.bash           # Shared test fixtures and mocks
        ├── install-bats-libs.sh       # Install BATS test dependencies
        └── clean-bats.sh              # Remove BATS libraries
```

## Usage

### Project Setup Scripts

#### Minimal Setup (local only)

Creates a new project with git and beads initialized, no remote:

```bash
.claude/scripts/project-setup-minimal.sh <project-name>
```

Example:
```bash
.claude/scripts/project-setup-minimal.sh my-cool-app
```

Creates:
- Project directory with README.md and CLAUDE.md stubs
- Initialized git repository with initial commit
- Initialized beads issue tracker
- Claude integration configured

#### Full Setup (with remote)

Creates a new project with git, beads, and pushes to a remote:

```bash
.claude/scripts/project-setup-full.sh <project-name> <readme-path> <git-remote-url>
```

Example:
```bash
.claude/scripts/project-setup-full.sh my-cool-app ./brief.md git@github.com:user/my-cool-app.git
```

Both scripts accept a `PROJECTS_ROOT` environment variable to control where projects are created (defaults to current directory).

### New Project Setup

Bootstrap a new project with git, beads issue tracking, and Claude Code integration:

```
/new-project [arguments]
```

**Two modes:**

- **Full Setup** — 3 arguments: `<project-name> <readme-path> <git-remote-url>`
- **Minimal Setup** — 1 argument: `<project-name>`

Examples:
```
/new-project my-app                                           # Minimal: local only
/new-project my-app ./brief.md git@github.com:user/my-app.git # Full: with remote
```

If arguments are empty or ambiguous, Claude will ask which mode you want.

### Beads Orchestration

Run the automated development loop within Claude Code:

```
/beads-orchestrate [options]
```

Options:
- `--max=N` — Maximum parallel issues to process (default: 2, max: 3)
- `--once` — Run one batch only, don't loop
- `--dry-run` — Show what would be processed without executing
- `--batches=N` — Maximum batches before stopping (default: 10)
- `--spec=<path>` — Create beads from a spec document before processing

Examples:
```
/beads-orchestrate                          # Default: 2 issues/batch, 10 batches max
/beads-orchestrate --once                   # Single batch
/beads-orchestrate --dry-run                # Preview only
/beads-orchestrate --spec=./docs/feature.md # Create issues from spec first
```

## Test Dependencies

The setup scripts have BATS tests. To run them:

```bash
cd .claude/scripts

# Install BATS and assertion libraries (one-time)
.test/install-bats-libs.sh

# Run tests
.test/bats/bats/bin/bats .test/*.bats

# Clean up BATS libraries
.test/clean-bats.sh
```

Required BATS libraries (installed by the script):
- [bats-core](https://github.com/bats-core/bats-core)
- [bats-support](https://github.com/ztombol/bats-support)
- [bats-assert](https://github.com/ztombol/bats-assert)
- [bats-mock](https://github.com/jasonkarns/bats-mock)

## Architecture

The orchestration system uses a multi-model approach:

| Role | Model | Purpose |
|------|-------|---------|
| Orchestrator | Opus | Manages workflow, dispatches workers, handles merges |
| Implementer | Sonnet | Writes code in isolated git worktrees |
| Reviewer | Haiku | Reviews code, runs builds, approves/rejects |

Workers run as separate `claude --dangerously-skip-permissions` processes to prevent memory exhaustion in the orchestrator.
