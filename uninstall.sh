#!/bin/bash
# uninstall.sh — Remove claude hooks from the current git repo
# Usage: cd into any git repo, then run: bash ~/brainsquirt/uninstall.sh

if [ ! -d ".git" ]; then
  echo "Error: not a git repository"
  exit 1
fi

PROJECT_NAME=$(basename "$(pwd)")
echo "Removing claude hooks from: ${PROJECT_NAME}"

# Remove hooks (only if they're ours)
for hook in post-commit post-checkout; do
  HOOK_FILE=".git/hooks/${hook}"
  if [ -f "$HOOK_FILE" ]; then
    if grep -q "Claude changelog hook\|Claude branch context\|PROJECT_CHANGELOG\|BRANCH_CONTEXT" "$HOOK_FILE" 2>/dev/null; then
      rm "$HOOK_FILE"
      echo "  Removed ${hook} hook"
    else
      echo "  Skipped ${hook} hook (not ours)"
    fi
  fi
done

# Remove generated files
rm -f .claude/PROJECT_CHANGELOG.md .claude/BRANCH_CONTEXT.md
echo "  Removed context files"

# Clean up empty .claude dir
rmdir .claude 2>/dev/null

echo "Done."
