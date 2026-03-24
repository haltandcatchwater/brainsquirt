#!/bin/bash
# setup-global.sh — Configure git to auto-install hooks on git init/clone
# Usage: bash setup-global.sh
# This sets up a global git template so every new repo gets the hooks automatically.

HOOKS_DIR="$(cd "$(dirname "$0")" && pwd)"
TEMPLATE_DIR="$HOME/.git-templates/hooks"

echo "Setting up global git template..."

mkdir -p "$TEMPLATE_DIR"

# Copy hooks to template
cp "$HOOKS_DIR/post-commit" "$TEMPLATE_DIR/post-commit"
cp "$HOOKS_DIR/post-checkout" "$TEMPLATE_DIR/post-checkout"
chmod +x "$TEMPLATE_DIR/post-commit" "$TEMPLATE_DIR/post-checkout"

# Copy rotate.sh alongside hooks so post-commit can find it
cp "$HOOKS_DIR/rotate.sh" "$TEMPLATE_DIR/rotate.sh"
chmod +x "$TEMPLATE_DIR/rotate.sh"

# Set global config
git config --global init.templateDir "$HOME/.git-templates"

echo "Done! Every git init/clone will now include the hooks."
echo ""
echo "To undo: git config --global --unset init.templateDir"
