#!/bin/bash
# backfill.sh — Generate PROJECT_CHANGELOG.md from git history
# Usage: cd into any git repo, then run: bash ~/brainsquirt/backfill.sh [since]
# Example: bash ~/brainsquirt/backfill.sh "3 months ago"

SINCE="${1:-6 months ago}"
OUTPUT=".claude/PROJECT_CHANGELOG.md"

if [ ! -d ".git" ]; then
  echo "Error: not a git repository"
  exit 1
fi

mkdir -p .claude

PROJECT_NAME=$(basename "$(pwd)")

cat > "$OUTPUT" << 'HEADER'
# Project Changelog (Auto-Generated)

This file is maintained automatically by git hooks.
Claude should read this at session start for recent project history.
Do not edit manually — it will be overwritten.

## Weekly Summaries

## Recent Commits

HEADER
echo "" >> "$OUTPUT"

# Generate changelog entries from git log
git log --since="$SINCE" --pretty=format:"%H|%ai|%s" --reverse | while IFS='|' read -r hash date message; do
  # Get changed files for this commit
  files=$(git diff-tree --no-commit-id --name-only -r "$hash" 2>/dev/null | head -10 | tr '\n' ', ' | sed 's/,$//')
  file_count=$(git diff-tree --no-commit-id --name-only -r "$hash" 2>/dev/null | wc -l | tr -d ' ')

  # Truncate date to just date + time
  short_date=$(echo "$date" | cut -d' ' -f1,2 | cut -d':' -f1,2)

  echo "---" >> "$OUTPUT"
  echo "**${short_date}** | \`${message}\`" >> "$OUTPUT"
  if [ "$file_count" -gt 10 ]; then
    echo "Files (${file_count}): ${files}..." >> "$OUTPUT"
  else
    echo "Files: ${files}" >> "$OUTPUT"
  fi
  echo "" >> "$OUTPUT"
done

TOTAL=$(git log --since="$SINCE" --oneline | wc -l | tr -d ' ')
echo "Generated $OUTPUT ($TOTAL commits since '$SINCE')"

# Run rotation if over 100 entries
if [ "$TOTAL" -gt 100 ]; then
  bash "$(dirname "$0")/rotate.sh" "$OUTPUT"
fi
