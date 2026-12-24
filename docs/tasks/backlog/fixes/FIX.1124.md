---
id: "FIX.1124"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
review: {"reviewer": "fresh reviewer first start", "day": "2026-12-24", "sha": "f4dc39ee0da3", "verdict": "land", "check": ["config_include_smoke"], "source": "<storage>/topics/bugfixing-1223/review-1124.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1124"]
stage: "handed-over"
branch: "fix/1124-first-start-dirs-b-1224@f4dc39ee0da39ed870eb55bfafd2f1380b171a77"
worktree: "mume3d-bf-1124"
stage_note: "Main cured it in 91001b94b6; the branch adds the check that holds it. A real headless first start on empty user folders logged no Couldn't open directory line; without the guard the check fails. Gate 4 of 4, 10 Python modules; review LAND."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1124", "branch": "fix/1124-first-start-dirs-b-1224@f4dc39ee0da39ed870eb55bfafd2f1380b171a77", "started": "2026-12-24T12:09:16Z"}
---

# FIX.1124 — First start logs 'Couldn't open directory' for user://config/system and user://config/templates
## Goal and scope

A fresh install's first start logs four engine errors, twice each: `ERROR: Couldn't open directory at path "user://config/system"` and `"user://config/templates"`. They come from `ConfigTree.files_under` (`src/runtime/hud/config_tree.gd`, `DirAccess.get_files_at` / `get_directories_at` on a folder that does not exist yet), called through `CommandRunner.load_rules`. The game keeps running; a player sees the lines only in the log, but they read as failures in every first-start report.

Fact and owner: the user's config tree, `config_tree.gd` (`tools/facts.py who config_tree.gd`).

## Acceptance

- A first start with an empty user folder logs no `Couldn't open directory` line.
- The root cause is fixed once (the folders that the rules read exist before they are read, or the reader asks whether a folder exists through one path), not by silencing the engine message.

## Validation

A smoke that starts the rules on an empty user folder and fails on the engine error line; `tools/quick_gate.sh`.

Named checks: a new test: config_tree_first_start_smoke.gd (to be written by the fix: starting the rules on an empty user folder logs no `Couldn't open directory` line).

## Decisions and evidence

Seen 2026-12-12 in the launcher check of 0.2.1 (fresh install with the public v0.2.0 launcher, isolated home): REPORT.md in the scratch folder launcher-check-0.2.1 and `launcher-linux.log` there. The coordinator asked for this ticket.

## Handoff / resume

Updated: 2026-12-12 Europe/Berlin
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: find the root cause
Blockers / unverified: none

## Refresh 2026-12-22

Likely gone: 91001b94b6 (2026-12-14, two days after this was filed) makes `files_under()` in src/runtime/hud/config_tree.gd return when the folder is missing. Not proven. Next: one start on fresh user data, count the four lines, then close or go on.

## Note 2026-12-22

Fixed on main by 91001b94b6 (2026-12-14). Evidence: files_under() in src/runtime/hud/config_tree.gd:51 is the only reader of a user folder and returns before listing when dir_exists_absolute() is false; the other listing reads SYSTEM, a shipped folder. 66 game test logs of 2026-12-22 hold no 'Couldn't open directory' line. Not done: a start of the installed release on an empty user folder. Proposed: close as fixed; the next release check on a fresh install (launcher check) covers the rest.

## Independent review 2026-12-24 · f4dc39ee0da3 · fresh reviewer first start

- reviewer: fresh reviewer first start
- day: 2026-12-24
- sha: f4dc39ee0da3
- verdict: land
- check: config_include_smoke
- source: <storage>/topics/bugfixing-1223/review-1124.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
