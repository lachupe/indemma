---
id: "FIX.1731"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "fix-1731"
verification: {"test": "After leaving a guild room or opening the guild for a new teacher who gives no table, GuildWindow shows the asking/empty state and not the previous teacher's rows or title."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/trade_windows_smoke.gd"
deep_check: "Stand-in play test moving between guild rooms; no extra deep check needed beyond trade_windows_smoke once TradeState clears teachers on room change and GuildWindow stops falling back to an unrelated teacher"
track: "Testing track"
implementers: ["59a33874-7d2c-4e6a-a373-bb80c91712bb", "Testing track", "fix-1731", "indemma-fixer subagent 59a33874"]
review: {"reviewer": "indemma-reviewer subagent 216c0987", "day": "2026-12-25", "sha": "dc38cf1069e8", "verdict": "land", "check": ["trade_windows_smoke"], "source": "subagent 216c0987-900c-4904-aba3-1c92ff519cbe", "topic": {}, "recorded_by": "unregistered"}
stage: "baking"
branch: "fix/1731-guild-old-teacher"
worktree: "mume3d-fix-1731"
stage_note: "package nl1515"
assignment: {"session": "59a33874-7d2c-4e6a-a373-bb80c91712bb", "name": "fix-1731", "machine": "archalpha", "worktree": "mume3d-fix-1731", "branch": "fix/1731-guild-old-teacher", "started": "2026-12-25T12:44:07Z"}
---

# FIX.1731 — Guild window shows the previous teacher's table for a new teacher that gives none
## Goal and scope

Request: Testing track handover 2026-12-25 — "the guild window may show the last teacher's table for a new teacher that gives none".
Outcome: Clear stale teacher tables when leaving a guild room (or opening for a new room/teacher) and do not fall back to an unrelated teacher's table when a named keeper has not answered. Preserve multi-teacher tabs within the same room.
Depends on: none
Constraints: Multi-teacher tabs in the same room (guild G4) and empty-state wording after ended requests (FIX.1716) must keep working.

## Acceptance

- After receiving teacher A's table in room 1, moving to room 2 and opening the guild for teacher B (who gives no table) shows the asking/empty state ("No teacher answered here" once `guild.list` finishes `done`) and never teacher A's title or rows.
- Two teachers answering in the same room still appear as two tabs in `GuildWindow.tabs`.

## Validation

- `tests/trade_windows_smoke.gd`

## Decisions and evidence

Confirmed 2026-12-25 in headless Godot (see below).

## Handoff / resume

Updated: 2026-12-25 +0100
Commit: none
Implemented: none
Validation: reproduced on main
Next action: fix in worktree `mume3d-fix-1731`
Blockers / unverified: none

## Confirmed 2026-12-25

Reproduced in headless Godot: after opening guild for Erestor in room 1001 and receiving Erestor's table, moving to room 1002 and calling open_guild('Glorfindel') where guild.list finishes 'done' with no teacher table leaves GuildWindow showing title='Erestor teaches spells' and Erestor's rows. Root causes: TradeState.entered() never clears teachers/last_teacher (unlike inn_offer and open_shop's reset_shop()), and GuildWindow.matching_teacher() falls back to state.last_teacher even when keeper is non-empty and unmatched.

## Independent review 2026-12-25 · dc38cf1069e8 · indemma-reviewer subagent 216c0987

- reviewer: indemma-reviewer subagent 216c0987
- day: 2026-12-25
- sha: dc38cf1069e8
- verdict: land
- check: trade_windows_smoke
- source: subagent 216c0987-900c-4904-aba3-1c92ff519cbe
- recorded_by: unregistered
