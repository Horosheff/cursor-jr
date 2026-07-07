#!/usr/bin/env bash
# Installs CursorJr globally for Cursor Desktop (macOS / Linux)
# Usage: ./scripts/install-plugin.sh
#
# Bash port of scripts/install-plugin.ps1. Copies the plugin, subagents,
# maintainer skill, rules and commands into ~/.cursor/.

set -euo pipefail

# --- Resolve paths (script lives in scripts/, root is its parent)
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/.." && pwd)"

cursor_home="$HOME/.cursor"
plugin_dest="$cursor_home/plugins/local/cursor-jr"

# Colors (fall back to empty if not a TTY)
if [ -t 1 ]; then
  C_CYAN=$'\033[36m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'; C_GRAY=$'\033[90m'; C_OFF=$'\033[0m'
else
  C_CYAN=""; C_GREEN=""; C_YELLOW=""; C_GRAY=""; C_OFF=""
fi

echo "${C_CYAN}CursorJr: installing...${C_OFF}"
echo "  from:   $root"
echo "  plugin: $plugin_dest"

# --- Local plugin copy (whole repo, minus git/dev noise)
rm -rf "$plugin_dest"
mkdir -p "$plugin_dest"
# rsync keeps this clean; exclude VCS and local mirrors
if command -v rsync >/dev/null 2>&1; then
  rsync -a --exclude='.git' --exclude='.cursor' "$root"/ "$plugin_dest"/
else
  # Fallback: cp then prune
  cp -R "$root"/. "$plugin_dest"/
  rm -rf "$plugin_dest/.git" "$plugin_dest/.cursor"
fi

# --- Version (best effort, no jq dependency)
ver="$(grep -o '"version"[[:space:]]*:[[:space:]]*"[^"]*"' "$root/.cursor-plugin/plugin.json" | head -1 | sed 's/.*"\([^"]*\)"$/\1/')"
ver="${ver:-unknown}"

# --- Task subagents (user-global)
agent_src="$root/agents"
task_user="$cursor_home/agents"
mkdir -p "$task_user"
for agent in cursor-jr.md cursor-jr-maintainer.md; do
  if [ -f "$agent_src/$agent" ]; then
    cp -f "$agent_src/$agent" "$task_user/"
    echo "${C_CYAN}Task subagent: $task_user/$agent${C_OFF}"
  fi
done

# --- Maintainer skill only (remove legacy skill dir first)
old_skill="$cursor_home/skills/cursor-jr"
if [ -d "$old_skill" ]; then
  rm -rf "$old_skill"
  echo "${C_YELLOW}Removed legacy skill: $old_skill${C_OFF}"
fi
skill_src="$root/skills/cursor-jr-knowledge-base"
skill_dest="$cursor_home/skills/cursor-jr-knowledge-base"
if [ -d "$skill_src" ]; then
  rm -rf "$skill_dest"
  mkdir -p "$(dirname "$skill_dest")"
  cp -R "$skill_src" "$skill_dest"
  echo "${C_CYAN}Maintainer skill: $skill_dest${C_OFF}"
fi

# --- Rules (user-global)
rules_dest="$cursor_home/rules"
mkdir -p "$rules_dest"
for rule in cursor-jr-routing.mdc cursor-jr-knowledge-refresh.mdc; do
  if [ -f "$root/rules/$rule" ]; then
    cp -f "$root/rules/$rule" "$rules_dest/"
    echo "${C_CYAN}Rule: $rules_dest/$rule${C_OFF}"
  fi
done

# --- Commands (user-global)
cmd_dest="$cursor_home/commands"
mkdir -p "$cmd_dest"
for cmd in cursor-jr.md cursor-jr-sync.md cursor-jr-maintain.md cursor-jr-health.md; do
  if [ -f "$root/commands/$cmd" ]; then
    cp -f "$root/commands/$cmd" "$cmd_dest/"
    echo "${C_CYAN}Command: $cmd_dest/$cmd${C_OFF}"
  fi
done

# --- Project mirror (optional, for this repo)
proj_agents="$root/.cursor/agents"
mkdir -p "$proj_agents"
for agent in cursor-jr.md cursor-jr-maintainer.md; do
  if [ -f "$agent_src/$agent" ]; then
    cp -f "$agent_src/$agent" "$proj_agents/"
  fi
done
echo "${C_CYAN}Project mirror: $proj_agents${C_OFF}"

echo "${C_GREEN}Done. Restart Cursor to load CursorJr v$ver.${C_OFF}"
echo "${C_GRAY}Invoke: Task(cursor-jr) or Task(cursor-jr-maintainer) in ~/.cursor/agents/${C_OFF}"
