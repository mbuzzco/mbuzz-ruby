#!/usr/bin/env bash
# Agent-agnostic command guard. Reads a shell command from $1 (or stdin), exits 2 with a fix-it message if it is banned.
# Any agent's pre-tool hook can call this (Claude Code adapter: ../claude_adapter.sh). Humans can call it too.
# Incidents behind each rule: ai_framework/evidence/survey_apps_2026-11-28.md
cmd="${1:-$(cat)}"
block () { echo "BLOCKED: $1" >&2; exit 2; }
echo "$cmd" | grep -Eq 'git +(add +(-A|--all|\.|-u)( |$)|commit +(.* )?(-[a-zA-Z]*a[a-zA-Z]*|--all)( |$))' && block "Stage by explicit path. Parallel sessions share this checkout: git add path/one path/two."
echo "$cmd" | grep -Eq 'git +(stash|reset +--hard|clean +-[a-z]*f|checkout +-- +\.)' && block "stash/reset --hard/clean/checkout -- . destroys other sessions' uncommitted work. Ask Vlad."
echo "$cmd" | grep -Eiq 'co-authored-by|generated with \[?claude' && block "No Co-Authored-By or Generated-with lines. Vlad is the sole author."
echo "$cmd" | grep -Eq 'kamal +(deploy|redeploy|rollback)|terraform +apply|db:(seed:replant|reset|drop|setup|schema:load|truncate_all)' && block "Production deploys and destructive DB tasks are Vlad's. Print the command and stop."
exit 0
