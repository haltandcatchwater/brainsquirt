#!/bin/bash
# install.sh — Install claude hooks into the current git repo
# Usage: cd into any git repo, then run: bash ~/brainsquirt/install.sh

HOOKS_DIR="$(cd "$(dirname "$0")" && pwd)"

if [ ! -d ".git" ]; then
  echo "Error: not a git repository"
  exit 1
fi

PROJECT_NAME=$(basename "$(pwd)")
GIT_HOOKS_DIR=".git/hooks"

echo "Installing claude hooks into: ${PROJECT_NAME}"

# Install post-commit hook
if [ -f "${GIT_HOOKS_DIR}/post-commit" ]; then
  echo "  post-commit hook already exists, appending..."
  echo "" >> "${GIT_HOOKS_DIR}/post-commit"
  echo "# --- Claude changelog hook ---" >> "${GIT_HOOKS_DIR}/post-commit"
  cat "${HOOKS_DIR}/post-commit" | tail -n +2 >> "${GIT_HOOKS_DIR}/post-commit"
else
  cp "${HOOKS_DIR}/post-commit" "${GIT_HOOKS_DIR}/post-commit"
fi
chmod +x "${GIT_HOOKS_DIR}/post-commit"
echo "  ✓ post-commit hook installed"

# Install post-checkout hook
if [ -f "${GIT_HOOKS_DIR}/post-checkout" ]; then
  echo "  post-checkout hook already exists, appending..."
  echo "" >> "${GIT_HOOKS_DIR}/post-checkout"
  echo "# --- Claude branch context hook ---" >> "${GIT_HOOKS_DIR}/post-checkout"
  cat "${HOOKS_DIR}/post-checkout" | tail -n +2 >> "${GIT_HOOKS_DIR}/post-checkout"
else
  cp "${HOOKS_DIR}/post-checkout" "${GIT_HOOKS_DIR}/post-checkout"
fi
chmod +x "${GIT_HOOKS_DIR}/post-checkout"
echo "  ✓ post-checkout hook installed"

# Create .claude directory
mkdir -p .claude

# Add context files to .gitignore if not already there
if [ -f ".gitignore" ]; then
  if ! grep -q "PROJECT_CHANGELOG.md" .gitignore 2>/dev/null; then
    echo "" >> .gitignore
    echo "# Claude context files (auto-generated)" >> .gitignore
    echo ".claude/PROJECT_CHANGELOG.md" >> .gitignore
    echo ".claude/BRANCH_CONTEXT.md" >> .gitignore
    echo "  ✓ Added context files to .gitignore"
  fi
else
  cat > .gitignore << 'EOF'
# Claude context files (auto-generated)
.claude/PROJECT_CHANGELOG.md
.claude/BRANCH_CONTEXT.md
EOF
  echo "  ✓ Created .gitignore with context file entries"
fi

# Run backfill
echo ""
echo "Running backfill..."
bash "${HOOKS_DIR}/backfill.sh" "6 months ago"

# Generate initial branch context
BRANCH=$(git rev-parse --abbrev-ref HEAD)
# Simulate post-checkout with branch flag
bash "${HOOKS_DIR}/post-checkout" "HEAD" "HEAD" "1"

echo ""
echo "Done! Claude context files are in .claude/"
echo "  - PROJECT_CHANGELOG.md (commit history)"
echo "  - BRANCH_CONTEXT.md (current branch state)"
echo ""
echo "Add this to your CLAUDE.md:"
echo '  At session start, read .claude/PROJECT_CHANGELOG.md and .claude/BRANCH_CONTEXT.md for current project state.'
