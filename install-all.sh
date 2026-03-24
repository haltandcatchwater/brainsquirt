#!/bin/bash
# install-all.sh — Install claude hooks into all git repos under home directory
# Usage: bash ~/brainsquirt/install-all.sh

HOOKS_DIR="$(cd "$(dirname "$0")" && pwd)"
HOME_DIR="$HOME"

echo "=== Installing Claude hooks into all git repos ==="
echo ""

INSTALLED=0
SKIPPED=0

for dir in "$HOME_DIR"/*/; do
  if [ -d "${dir}.git" ]; then
    PROJECT=$(basename "$dir")
    echo "--- ${PROJECT} ---"
    cd "$dir"
    bash "${HOOKS_DIR}/install.sh"
    echo ""
    INSTALLED=$((INSTALLED + 1))
  fi
done

echo "=== Done: ${INSTALLED} repos configured ==="
