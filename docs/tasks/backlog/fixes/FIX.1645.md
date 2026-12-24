---
id: "FIX.1645"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Online testing"
verification: {"scenario": "It asks again when free, or says how to retry."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
review: {"reviewer": "Opus reviewer subagent", "day": "2026-12-24", "sha": "873bca029d", "verdict": "land", "check": ["trade_windows_smoke"], "source": "subagent a2b63894b343166a2", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19"}
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "98eadd96-ad25-5797-8023-ee0843e66119", "Online testing", "Tickets Verification"]
stage: "baking"
branch: "fix/1645-guild-busy-1224@873bca029d"
worktree: "mume3d-f1645"
stage_note: "package wide1224e"
assignment: {"session": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "name": "Online testing", "machine": "archalpha", "worktree": "mume3d-f1645", "branch": "fix/1645-guild-busy-1224@873bca029d", "started": "2026-12-24T19:18:33Z"}
---

# FIX.1645 — Guild window stays on 'refused: busy' when opened right after Info
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: Click Info, then Guild at once: unchanged 14 s later. Reproduced three times on the stand-in.
Outcome: It asks again when free, or says how to retry.

## Acceptance

- It asks again when free, or says how to retry.

## Validation

trade_windows_smoke (opening_waits_for_quiet_read).

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.

## Note 2026-12-24

fix/1645-refix-1224 @ 1155ec0151, pushed. A guild, shop or trophies window whose opening request is held back (gate shut or an operation running) now says it waits, asks once when free, and drops it on close (TradeWindows.ask_opening, TradeState.held_back). Gate unchanged. Unrun: all of it (no Godot, tests, import or gate; new check in tests/trade_windows_smoke.gd never ran, GDScript not parsed). Not handed over, not to be closed.

## Check 2026-12-24

trade_windows_smoke (opening_waits_for_quiet_read) on fix/1645-guild-busy-1224 @ 873bca029d, gated on the rented machine and reviewed; it replaces the untested fix/1645-refix-1224, which must not land beside it.

## Independent review 2026-12-24 · 873bca029d · Opus reviewer subagent

- reviewer: Opus reviewer subagent
- day: 2026-12-24
- sha: 873bca029d
- verdict: land
- check: trade_windows_smoke
- source: subagent a2b63894b343166a2
- recorded_by: 04e012fb-be8c-5c49-bc41-615bb09e7e19
