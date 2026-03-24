# BrainSquirt

Git hooks that give your AI coding assistant a memory.

Every time you commit, BrainSquirt writes a structured changelog your AI agent reads at session start. Every time you switch branches, it writes branch context. Old entries compress into weekly summaries automatically — so your agent always has both the recent detail and the long-term timeline.

No more re-explaining where you left off. No more stale context. No more "I was working on X in another terminal."

## What it does

| Hook | Trigger | Writes |
|------|---------|--------|
| `post-commit` | Every commit | `.claude/PROJECT_CHANGELOG.md` — structured commit log with files changed |
| `post-checkout` | Branch switch | `.claude/BRANCH_CONTEXT.md` — current branch, ahead/behind, changed files |

When the changelog exceeds 100 entries, the oldest are compressed into weekly summaries:

```
## Weekly Summaries

**2026-03-10 → 2026-03-14** | 47 commits | areas: src/pipeline, src/api, tests
  - Add retry logic to enrichment pipeline
  - Fix race condition in batch processor
  - Refactor API auth middleware
  - ...and 44 more

## Recent Commits

---
**2026-03-15 12:30** | `Add webhook endpoint for Stripe events`
Files: src/api/webhooks.ts, src/handlers/stripe.ts
```

Your AI agent gets full-resolution recent history and compressed older history in a single file.

## Install

### Single repo

```bash
git clone https://github.com/haltandcatchwater/brainsquirt.git ~/brainsquirt
cd your-project
bash ~/brainsquirt/install.sh
```

This will:
- Install `post-commit` and `post-checkout` hooks
- Backfill the changelog from the last 6 months of git history
- Generate initial branch context
- Add context files to `.gitignore`

### All repos

```bash
bash ~/brainsquirt/install-all.sh
```

Installs into every git repo in your home directory.

### Auto-install on new repos

```bash
bash ~/brainsquirt/setup-global.sh
```

Sets up a global git template so every `git init` and `git clone` includes the hooks automatically.

## Backfill

When you install, the last 6 months of history are backfilled by default. To customize:

```bash
cd your-project
bash ~/brainsquirt/backfill.sh "1 year ago"
```

## Uninstall

```bash
cd your-project
bash ~/brainsquirt/uninstall.sh
```

To undo global auto-install:

```bash
git config --global --unset init.templateDir
```

## Tell your agent to read the files

Add this to your `CLAUDE.md` (or equivalent config for your AI tool):

```
At session start, read .claude/PROJECT_CHANGELOG.md and .claude/BRANCH_CONTEXT.md for current project state.
```

## How it works

**Changelog** — Each commit appends a structured entry with timestamp, message, and changed files. When the file exceeds 100 entries, the oldest are grouped by ISO week and compressed into summaries showing commit count, active directories, and representative messages.

**Branch context** — On checkout, writes the current branch, base branch, ahead/behind counts, all commits on the branch, and all changed files. Gives your agent immediate spatial awareness of where you are in the repo.

**No dependencies** — Pure bash. Works on macOS, Linux, and Windows (Git Bash/WSL).

## Files

```
brainsquirt/
├── post-commit       # Hook: appends to changelog, triggers rotation
├── post-checkout     # Hook: writes branch context
├── rotate.sh         # Compresses old entries into weekly summaries
├── backfill.sh       # One-time: generates changelog from git history
├── install.sh        # Install hooks into one repo
├── install-all.sh    # Install hooks into all repos under ~/
├── setup-global.sh   # Configure git templates for auto-install
└── uninstall.sh      # Remove hooks from a repo
```

## Why

AI coding agents lose context between sessions. You start a new chat and spend the first 10 minutes re-explaining what you were working on, what branch you're on, what changed since last time.

Memory files help, but they go stale. Your agent reads a description of your codebase that was written two weeks ago and gives you confidently wrong answers.

BrainSquirt solves the temporal problem — your agent always knows what happened and when. For structural awareness (how your code is shaped, not just what changed), pair it with a topology tool that queries the live code graph.

## License

AGPL-3.0 — free for open source use. For commercial licensing, contact Angelo Regalbuto.
