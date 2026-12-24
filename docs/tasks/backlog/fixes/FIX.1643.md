---
id: "FIX.1643"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Online testing"
verification: {"scenario": "The player reads both."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
review: {"reviewer": "Sonnet reviewer", "day": "2026-12-24", "sha": "7b757b216b", "verdict": "land", "check": ["menu_smoke"], "source": "fresh subagent, 2026-12-24; held e83d6eaea7, passed the fixes", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19"}
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "98eadd96-ad25-5797-8023-ee0843e66119", "Online testing", "Tickets Verification"]
stage: "baking"
branch: "fix/1643-notice-line-1224"
worktree: "mume3d-f1643"
stage_note: "package wide1224g"
assignment: {"session": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "name": "Online testing", "machine": "archalpha", "worktree": "mume3d-f1643", "branch": "fix/1643-notice-line-1224", "started": "2026-12-24T20:04:14Z"}
---

# FIX.1643 — Messages told to the status line reach no player, and #createticket's answer is not in the Log
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: ui.tell() (43 call sites) ends in StatusNotice.told, which only the inspector hears; #createticket answers with write_notice (Main, Info), so the compact Log shows nothing.
Outcome: The player reads both.

## Acceptance

- The player reads both.

## Validation

A smoke of the reported case, then the stand-in play test.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.

## Note 2026-12-24

Branch fix/1643-refix-1224 (pushed, not handed over). The #createticket half was already on main (b248b932bd). Changed: ui.tell() words now go to the Log (ConsolePanel.write_status, wired to StatusNotice.told in map_explorer.gd), a repeat of the last words left out, also when other Log lines came between. Unrun: everything (no Godot, tests, imports, gate, screenshots), including the new check in tests/menu_smoke.gd; smokes that count Log lines (input_layer, quiet_looks, capture_console, log_settings) may need a look. No independent review. To look at: how noisy the Log is while walking (Offline step, Live position), and on leaving the game.

## Decision 2026-12-24

The user, on where the messages go: "1 But also probably we need some sort of system log? May be as an extra view? In communications dialog? Restore the notification line right above quick actions bar, just for now, if it is easy" (1 = failures, results, data collection and position go to the Log, the chatter is deleted). The system log view is not part of this ticket. Validation: menu_smoke.

## Independent review 2026-12-24 · 7b757b216b · Sonnet reviewer

- reviewer: Sonnet reviewer
- day: 2026-12-24
- sha: 7b757b216b
- verdict: land
- check: menu_smoke
- source: fresh subagent, 2026-12-24; held e83d6eaea7, passed the fixes
- recorded_by: 04e012fb-be8c-5c49-bc41-615bb09e7e19
