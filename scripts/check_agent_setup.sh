#!/usr/bin/env bash
# Static conformance test for the agent-agnostic layout. Read-only: never modifies the repo it inspects.
# Usage: bash check_repo.sh /path/to/repo [A|B]   Phase A = enforcement only (C7-C13), phase B (default) = full layout. Exit 0 = conforms, 1 = at least one FAIL. PRE lines are preconditions, not failures.
# This is the RED/GREEN test for rollout. Written before any repo was changed (see 6_rollout_protocol.md).
R="${1:?usage: check_repo.sh /path/to/repo [A|B]}"; PHASE="${2:-B}"; cd "$R" || exit 2
fails=0
ok ()   { echo "PASS $1"; }
bad ()  { echo "FAIL $1"; fails=$((fails+1)); }
pre ()  { echo "PRE  $1"; }
chk ()  { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
chkc () { if [ "$PHASE" = "A" ]; then echo "SKIP $1 (content check, phase B only)"; else chk "$1" "$2"; fi; }

# Preconditions (rollout must never touch a dirty checkout: other terminals may be working in it)
[ -z "$(git status --porcelain 2>/dev/null)" ] && pre "working tree clean" || pre "WORKING TREE DIRTY: do not roll out here, use a worktree"

# Layer 1: portable core
chkc "C1 AGENTS.md exists, 120 lines or fewer"        '[ -f AGENTS.md ] && [ "$(wc -l < AGENTS.md)" -le 120 ]'
chkc "C2 AGENTS.md routing links all resolve"          '[ -f AGENTS.md ] && ! grep -oE "agents/[A-Za-z0-9_./-]+\.md" AGENTS.md | sort -u | while read -r f; do [ -f "$f" ] || echo missing; done | grep -q missing'
chkc "C3 agents/code.md exists"                        '[ -f agents/code.md ]'

# Layer 3: adapters stay thin and point at the core
chkc "C4 CLAUDE.md imports @AGENTS.md"                 '[ -f CLAUDE.md ] && grep -qE "^@AGENTS\.md" CLAUDE.md'
chkc "C5 CLAUDE.md is 60 lines or fewer"               '[ -f CLAUDE.md ] && [ "$(wc -l < CLAUDE.md)" -le 60 ]'
na ()   { echo "N/A  $1 (nothing to check yet; does not count as a pass)"; }
if [ -d .claude/rules ] && [ -n "$(ls -A .claude/rules)" ]; then chkc "C6 every .claude/rules file is a symlink into agents/" '[ ! -d .claude/rules ] || ! find .claude/rules -type f -o -type l | while read -r f; do [ -L "$f" ] && readlink "$f" | grep -q "agents/" || echo notlink; done | grep -q notlink'; else na "C6 .claude/rules symlinks"; fi

# Layer 2: enforcement below the agent
chk "C7 bin/gate exists, executable, named in AGENTS.md or CLAUDE.md" '[ -x bin/gate ] && grep -qs "bin/gate" AGENTS.md CLAUDE.md'
chk "C8 a commit-msg trailer block exists (.githooks/commit-msg, or in lefthook/overcommit config)" '[ -x .githooks/commit-msg ] || grep -qs "commit-msg\|commit_msg\|CommitMsg" lefthook.yml .overcommit.yml'
chk "C9 git hooks wired without bypassing an existing manager (core.hooksPath=.githooks only if no lefthook/overcommit)" '{ [ -f lefthook.yml ] || [ -f .overcommit.yml ]; } && [ -z "$(git config core.hooksPath)" ] || [ "$(git config core.hooksPath)" = ".githooks" ]'
chk "C10 portable guard present and blocks git add -A" '[ -x scripts/guard_command.sh ] && ! scripts/guard_command.sh "git add -A" >/dev/null 2>&1'
chk "C11 guard allows an explicit-path add"            '[ -x scripts/guard_command.sh ] && scripts/guard_command.sh "git add a.md" >/dev/null 2>&1'
chk "C12 committed .claude/settings.json is valid JSON" '[ -f .claude/settings.json ] && jq -e . .claude/settings.json >/dev/null 2>&1'
chk "C13 every hook command in settings.json points at an existing script" '[ -f .claude/settings.json ] && ! jq -r "[.hooks[]?[]?.hooks[]?.command] | .[]" .claude/settings.json 2>/dev/null | sed "s#\"\$CLAUDE_PROJECT_DIR\"/##; s#\$CLAUDE_PROJECT_DIR/##" | awk "{print \$1}" | while read -r c; do [ -e "$c" ] || echo missing; done | grep -q missing'
if [ -f CLAUDE.md ] && [ -f agents/code.md ]; then chkc "C14 no rule duplicated: guide text is not copied into CLAUDE.md" '[ ! -f CLAUDE.md ] || [ ! -f agents/code.md ] || ! grep -vE "^(#|$|@|---)" agents/code.md | head -5 | while read -r l; do grep -qxF "$l" CLAUDE.md && echo dup; done | grep -q dup'; else na "C14 duplication check"; fi

echo "---"; [ $fails -eq 0 ] && echo "RESULT: conforms" || echo "RESULT: $fails check(s) FAIL"
exit $([ $fails -eq 0 ] && echo 0 || echo 1)
