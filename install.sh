#!/usr/bin/env bash
# Install Claude skills and commands into ~/.claude
set -e

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"

echo "Installing Claude skills from $REPO_DIR to $CLAUDE_DIR"

# Install skills
if [ -d "$REPO_DIR/skills" ]; then
  mkdir -p "$CLAUDE_DIR/skills"
  for skill_dir in "$REPO_DIR/skills"/*/; do
    skill_name="$(basename "$skill_dir")"
    dest="$CLAUDE_DIR/skills/$skill_name"
    mkdir -p "$dest"
    cp "$skill_dir/SKILL.md" "$dest/SKILL.md"
    echo "  skill: $skill_name"
  done
fi

# Install commands
if [ -d "$REPO_DIR/commands" ]; then
  mkdir -p "$CLAUDE_DIR/commands"
  for cmd_file in "$REPO_DIR/commands"/*.md; do
    cmd_name="$(basename "$cmd_file")"
    cp "$cmd_file" "$CLAUDE_DIR/commands/$cmd_name"
    echo "  command: $cmd_name"
  done
fi

echo "Done."
