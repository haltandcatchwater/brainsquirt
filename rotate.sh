#!/bin/bash
# rotate.sh — Compress old changelog entries into weekly summaries
# Called by post-commit when entry count exceeds 100.
# Usage: bash rotate.sh .claude/PROJECT_CHANGELOG.md

OUTPUT="$1"
if [ -z "$OUTPUT" ] || [ ! -f "$OUTPUT" ]; then
  echo "Usage: rotate.sh <changelog-file>"
  exit 1
fi

TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

# Find where "## Recent Commits" starts
RECENT_LINE=$(grep -n "^## Recent Commits" "$OUTPUT" | head -1 | cut -d: -f1)
if [ -z "$RECENT_LINE" ]; then
  # No section header found, can't rotate
  exit 0
fi

# Extract everything after "## Recent Commits"
ENTRIES_START=$((RECENT_LINE + 1))
tail -n +"$ENTRIES_START" "$OUTPUT" > "$TEMP_DIR/all_entries.txt"

# Count total entries
TOTAL=$(grep -c "^---$" "$TEMP_DIR/all_entries.txt")
if [ "$TOTAL" -le 100 ]; then
  exit 0
fi

# Split: entries to compress (oldest) vs entries to keep (newest 100)
KEEP_FROM_ENTRY=$((TOTAL - 99))  # keep last 100
KEEP_FROM_LINE=$(grep -n "^---$" "$TEMP_DIR/all_entries.txt" | sed -n "${KEEP_FROM_ENTRY}p" | cut -d: -f1)

# Extract old entries to compress
head -n $((KEEP_FROM_LINE - 1)) "$TEMP_DIR/all_entries.txt" > "$TEMP_DIR/old_entries.txt"

# Extract entries to keep
tail -n +"$KEEP_FROM_LINE" "$TEMP_DIR/all_entries.txt" > "$TEMP_DIR/keep_entries.txt"

# Parse old entries into weekly summaries
# Extract date and message from each entry, group by ISO week
CURRENT_WEEK=""
WEEK_START=""
WEEK_END=""
WEEK_COUNT=0
WEEK_MESSAGES=""
WEEK_FILES=""
SUMMARIES=""

while IFS= read -r line; do
  # Match date lines: **2026-03-10 16:37** | `message`
  if echo "$line" | grep -q '^\*\*[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}' ; then
    DATE=$(echo "$line" | grep -o '[0-9]\{4\}-[0-9]\{2\}-[0-9]\{2\}')
    MSG=$(echo "$line" | sed 's/.*`\(.*\)`.*/\1/')

    # Calculate week (Monday-based) using the date
    # Get the ISO week: YYYY-WNN
    WEEK=$(date -d "$DATE" '+%G-W%V' 2>/dev/null || date -j -f '%Y-%m-%d' "$DATE" '+%G-W%V' 2>/dev/null || echo "$DATE")

    if [ "$WEEK" != "$CURRENT_WEEK" ] && [ -n "$CURRENT_WEEK" ]; then
      # Flush previous week
      # Get top 3 most common directory prefixes from files
      TOP_DIRS=$(echo "$WEEK_FILES" | tr ',' '\n' | sed 's|/[^/]*$||' | sort | uniq -c | sort -rn | head -3 | awk '{print $2}' | tr '\n' ', ' | sed 's/,$//')
      [ -z "$TOP_DIRS" ] && TOP_DIRS="various"

      # Pick up to 3 representative commit messages
      TOP_MSGS=$(echo "$WEEK_MESSAGES" | head -3 | sed 's/^/  - /')
      EXTRA=$((WEEK_COUNT - 3))

      SUMMARY="**${WEEK_START} → ${WEEK_END}** | ${WEEK_COUNT} commits | areas: ${TOP_DIRS}"
      if [ "$EXTRA" -gt 0 ]; then
        SUMMARY="${SUMMARY}
${TOP_MSGS}
  - ...and ${EXTRA} more"
      else
        SUMMARY="${SUMMARY}
${TOP_MSGS}"
      fi
      SUMMARIES="${SUMMARIES}${SUMMARY}
"
      WEEK_COUNT=0
      WEEK_MESSAGES=""
      WEEK_FILES=""
    fi

    if [ "$WEEK" != "$CURRENT_WEEK" ]; then
      CURRENT_WEEK="$WEEK"
      WEEK_START="$DATE"
    fi
    WEEK_END="$DATE"
    WEEK_COUNT=$((WEEK_COUNT + 1))
    WEEK_MESSAGES="${WEEK_MESSAGES}${MSG}
"
  fi

  # Match file lines
  if echo "$line" | grep -q '^Files' ; then
    FLIST=$(echo "$line" | sed 's/^Files[^:]*: //')
    WEEK_FILES="${WEEK_FILES}${FLIST},"
  fi
done < "$TEMP_DIR/old_entries.txt"

# Flush last week
if [ "$WEEK_COUNT" -gt 0 ]; then
  TOP_DIRS=$(echo "$WEEK_FILES" | tr ',' '\n' | sed 's|/[^/]*$||' | sort | uniq -c | sort -rn | head -3 | awk '{print $2}' | tr '\n' ', ' | sed 's/,$//')
  [ -z "$TOP_DIRS" ] && TOP_DIRS="various"
  TOP_MSGS=$(echo "$WEEK_MESSAGES" | head -3 | sed 's/^/  - /')
  EXTRA=$((WEEK_COUNT - 3))

  SUMMARY="**${WEEK_START} → ${WEEK_END}** | ${WEEK_COUNT} commits | areas: ${TOP_DIRS}"
  if [ "$EXTRA" -gt 0 ]; then
    SUMMARY="${SUMMARY}
${TOP_MSGS}
  - ...and ${EXTRA} more"
  else
    SUMMARY="${SUMMARY}
${TOP_MSGS}"
  fi
  SUMMARIES="${SUMMARIES}${SUMMARY}
"
fi

# Find where existing weekly summaries section is
WEEKLY_LINE=$(grep -n "^## Weekly Summaries" "$OUTPUT" | head -1 | cut -d: -f1)

# Rebuild the file
{
  if [ -n "$WEEKLY_LINE" ]; then
    # Keep everything up to and including "## Weekly Summaries"
    head -n "$WEEKLY_LINE" "$OUTPUT"
    echo ""
    # Existing summaries (between ## Weekly Summaries and ## Recent Commits)
    BETWEEN_START=$((WEEKLY_LINE + 1))
    BETWEEN_END=$((RECENT_LINE - 1))
    if [ "$BETWEEN_END" -ge "$BETWEEN_START" ]; then
      sed -n "${BETWEEN_START},${BETWEEN_END}p" "$OUTPUT" | sed '/^$/d'
      echo ""
    fi
    # New summaries
    echo "$SUMMARIES"
  else
    # No weekly section exists yet — create it
    head -n $((RECENT_LINE - 1)) "$OUTPUT"
    echo "## Weekly Summaries"
    echo ""
    echo "$SUMMARIES"
  fi
  echo "## Recent Commits"
  echo ""
  cat "$TEMP_DIR/keep_entries.txt"
} > "${OUTPUT}.tmp"

mv "${OUTPUT}.tmp" "$OUTPUT"

COMPRESSED=$(grep -c "^---$" "$TEMP_DIR/old_entries.txt")
echo "Rotated ${COMPRESSED} old entries into weekly summaries"
