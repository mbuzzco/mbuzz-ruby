#!/usr/bin/env bash
# Claude Code PreToolUse(Bash) adapter: unwraps the hook JSON and calls the portable guard. All logic lives in scripts/guard_command.sh.
exec "$(dirname "$0")/../../scripts/guard_command.sh" "$(jq -r '.tool_input.command // ""')"
