#!/usr/bin/env bash
# Symlink global Antigravity rules (GEMINI.md) and skills into the local config root.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANTIGRAVITY_CONFIG_DIR="${ANTIGRAVITY_CONFIG_DIR:-$HOME/.gemini/config}"
SKILLS_TARGET_DIR="$ANTIGRAVITY_CONFIG_DIR/skills"
RULES_TARGET="$ANTIGRAVITY_CONFIG_DIR/GEMINI.md"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"

mkdir -p "$ANTIGRAVITY_CONFIG_DIR" "$SKILLS_TARGET_DIR"

backup_if_real() {
  local target="$1"
  if [[ -e "$target" && ! -L "$target" ]]; then
    local backup="${target}.bak.${TIMESTAMP}"
    echo "Backing up existing $target -> $backup"
    mv "$target" "$backup"
  fi
}

link_item() {
  local src="$1"
  local dst="$2"
  backup_if_real "$dst"
  ln -sfn "$src" "$dst"
  echo "Linked: $dst -> $src"
}

link_item "$REPO_DIR/GEMINI.md" "$RULES_TARGET"

for skill_dir in "$REPO_DIR"/skills/*; do
  [[ -d "$skill_dir" ]] || continue
  skill_name="$(basename "$skill_dir")"
  link_item "$skill_dir" "$SKILLS_TARGET_DIR/$skill_name"
done

echo ""
echo "Active global Antigravity standards:"
ls -la "$RULES_TARGET"
ls -la "$SKILLS_TARGET_DIR"
