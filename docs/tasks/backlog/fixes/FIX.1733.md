---
id: "FIX.1733"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "fix-1733"
verification: {"test": "When a play queued in send_waiting cannot be sent (entry gate closed or pager/send refused), it is either held with a notice or reports the refusal rather than dropping silently."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/account_pager_smoke.gd"
deep_check: "No extra deep check beyond account_pager_smoke and account_screen_smoke"
track: "Testing track"
review: {"reviewer": "indemma-reviewer subagent 216c0987", "day": "2026-12-25", "sha": "db9025998402", "verdict": "land", "check": ["account_pager_smoke", "account_screen_smoke"], "source": "subagent 216c0987-900c-4904-aba3-1c92ff519cbe", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Testing track", "fix-1733", "indemma-fixer subagent 8a6bf232"]
stage: "handed-over"
branch: "fix/1733-pager-silent-play@55f3dc9eee7887447bb6c9c17444fbbc8b902543"
worktree: "mume3d-fix-1733"
stage_note: "ready for coordinator; review LAND (account_pager_smoke, account_screen_smoke) recorded"
assignment: {"session": "fix-1733", "name": "fix-1733", "machine": "archalpha", "worktree": "mume3d-fix-1733", "branch": "fix/1733-pager-silent-play@55f3dc9eee7887447bb6c9c17444fbbc8b902543", "started": "2026-12-25T15:17:00Z"}
---

# FIX.1733 — Play queued behind a paging character list is dropped silently when sending fails
## Goal and scope

Request: Testing track handover 2026-12-25 — "a play queued behind a paging character list may still be refused in silence (`send_waiting`)".
Outcome: Never drop a queued play in silence when `send_waiting()` runs (or when `send_line()` fails): if the entry gate closed meanwhile, hold the play with a notice as FIX.1720 does; if `answer_pager("q", true)` or sending fails, show a clear notice (and do not emit `play_requested` prematurely before the line actually goes, or handle the failure cleanly).
Depends on: none
Constraints: Preserve FIX.1720 held-play semantics ("enters when the world is ready", dropped with notice when choosing something else) and `account_pager_smoke.gd` pager flows.

## Acceptance

- When Play is queued behind an in-flight pager page and the entry gate is closed when the next page arrives, the play is held (`_held_play`) and `notice` explains it will enter when ready (instead of vanishing silently).
- When `answer_pager("q", true)` or `sender.call(line)` fails in `send_waiting()` (or `send_line()`), a visible warning notice is shown rather than failing silently.

## Validation

- `tests/account_pager_smoke.gd`
- `tests/account_screen_smoke.gd`

## Decisions and evidence

Confirmed 2026-12-25 in headless Godot (see below).

## Handoff / resume

Updated: 2026-12-25 +0100
Commit: none
Implemented: none
Validation: reproduced on main
Next action: fix in worktree `mume3d-fix-1733`
Blockers / unverified: none

## Confirmed 2026-12-25

Reproduced in headless Godot: in src/runtime/hud/account_screen.gd, play_now() emits play_requested as soon as send_line() queues _waiting_line while paging and more_button.disabled. When the next MMapper.Account.Chars arrives, send_waiting() clears _waiting_line and calls sender.call(line) ignoring its bool return value, and also returns silently if answer_pager('q', true) fails. With a refusing sender, _waiting_line and _held_play are empty, nothing is sent, and notice.visible stays false.

## Independent review 2026-12-25 · db9025998402 · indemma-reviewer subagent 216c0987

- reviewer: indemma-reviewer subagent 216c0987
- day: 2026-12-25
- sha: db9025998402
- verdict: land
- check: account_pager_smoke, account_screen_smoke
- source: subagent 216c0987-900c-4904-aba3-1c92ff519cbe
- recorded_by: unregistered
