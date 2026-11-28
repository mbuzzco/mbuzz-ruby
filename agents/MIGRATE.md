# Agent setup migration: mbuzz-ruby-agent-setup

This file is a work list, not documentation. Do one unticked step per session, as part of the work already being done here. Delete this file and `agents/migrate/` when `bash scripts/check_agent_setup.sh . A` is all PASS or N/A.

Status: Phase A, 0 of 4 steps done. (Update this line when you tick a step.)

## Why

Rules in this repo's CLAUDE.md are prose, and prose can be skipped. Phase A turns the mechanical ones into things that run: a command guard, a git commit-msg block, a gate command, and a committed Claude settings file. No instruction text moves in phase A, so behaviour should be identical except that banned things now fail.

## How to work this list (for the agent)

1. At the start of a work session, if any step is unticked, ask once: "This repo has an agent-setup step pending (step N, about 15 minutes). Do it first, or after the task?" If declined, drop it for the session. Never block the task.
2. Never work on a dirty checkout. Make a branch or worktree: `git worktree add ../mbuzz-ruby-agent-setup-agent-setup -b agent-setup`, or use the branch already in use if that is this repo's convention.
3. Run `bash scripts/check_agent_setup.sh . A` first and note which checks fail (RED).
4. Do one step. Run the check again. The checks named in the step must now PASS, and no other check may go from PASS to FAIL.
5. Stage by explicit path (never `git add -A`). Commit one step per commit: `chore(agent-setup): step N, <what>`. Push the branch.
6. If a check fails for a reason the step did not cause, or a step breaks something in this repo (tests, a hook, a deploy), stop. Roll back that step (`git revert <sha>` or delete the branch), tell Vlad what broke, and agree the fix before trying again.
7. Tick the step and update the status line in the same commit.
8. Git config is shared by every worktree of a repo. Never run `git config` inside a worktree for this migration: it changes the main checkout and every other terminal too. Settings like `core.hooksPath` are applied once, in the main checkout, after the branch is merged. Until then the check that needs it (C9) fails; that is expected, say so, and do not work around it.

## Steps

- [ ] 1. Command guard (checks C10, C11). `mkdir -p scripts && cp agents/migrate/guard_command.sh scripts/guard_command.sh && chmod +x scripts/guard_command.sh`. Blocks `git add -A`, `commit -a`, stash, `reset --hard`, `clean`, Co-Authored-By text, production deploys and destructive DB tasks. Test: `scripts/guard_command.sh "git add -A"` exits 2, `scripts/guard_command.sh "git add a.md"` exits 0.
- [ ] 2. Commit-msg trailer block (checks C8, C9). No hooks manager here. `mkdir -p .githooks && cp agents/migrate/commit-msg .githooks/commit-msg && chmod +x .githooks/commit-msg`, commit it, and after the branch is merged run `git config core.hooksPath .githooks` once in the main checkout (see rule 8). Fresh clones need the config too: add `git config core.hooksPath .githooks` to `bin/setup`. If a lefthook or overcommit config appears later, add the same grep inside it instead and do not set `core.hooksPath`.
- [ ] 3. Gate command (check C7). The suite is `bundle exec rake test` (Rakefile default). `printf "#!/usr/bin/env bash\nset -euo pipefail\nbundle exec rake test\n" > bin/gate && chmod +x bin/gate`, then name it in CLAUDE.md as the command that must pass before a commit or release.
- [ ] 4. Claude Code adapter (checks C12, C13). `mkdir -p .claude/hooks && cp agents/migrate/claude_adapter.sh .claude/hooks/ && chmod +x .claude/hooks/claude_adapter.sh`. Then copy `agents/migrate/settings.json` to `.claude/settings.json`, or merge its `hooks` block if the file exists. Add `permissions.deny` entries only for tools this repo's CLAUDE.md already bans. Verify deny syntax in `/permissions` before relying on it. Needs `jq`.

## Repo-specific warnings

- This is a published gem (`mbuzz-*.gem`, `bin/push_gem`). The guard does not block `gem push`, so releases are not guarded by this phase. Do not add them to the guard without Vlad.
- CLAUDE.md here is 5 lines. Its one rule (no client-specific values in a product repo) is judgement, not pattern-matchable, so phase A adds nothing for it. Do not invent a hook for it.
- The checkout at `~/code/mb/mbuzz-ruby` may have uncommitted work (a modified Gemfile.lock when this was written). Do the steps on a branch or worktree, not there.

## Rollback

Each step is one commit on a branch. Undo a step with `git revert <sha>`, or drop everything by deleting the branch. Steps 1 to 3 add files only (and one git config); step 4 adds `.claude/`. Nothing here edits existing source or tests.

## Not in this phase

Splitting CLAUDE.md into a thin core plus guides is phase B, done in a separate session after phase A has been used for real work. Slimming prose is a later step again. Do not combine them with phase A.

## Done

`bash scripts/check_agent_setup.sh . A` ends with `RESULT: conforms`. Then delete `agents/migrate/`, `agents/MIGRATE.md`, and the trigger line near the top of CLAUDE.md, and commit. Keep `scripts/check_agent_setup.sh` and `scripts/guard_command.sh`.
