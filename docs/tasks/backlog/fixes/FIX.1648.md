---
id: "FIX.1648"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Online testing"
verification: {"scenario": "Full key names are readable."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
review: {"reviewer": "Sonnet reviewer subagent", "day": "2026-12-24", "sha": "b5cf393998", "verdict": "land", "check": ["client_columns_smoke"], "source": "subagent ae6fed55e866ef0d4", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19"}
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "Online testing", "play testing"]
stage: "baking"
branch: "fix/1648-bindings-keys-1224@b5cf393998"
worktree: "mume3d-f1648"
stage_note: "package wide1224e"
assignment: {"session": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "name": "Online testing", "machine": "archalpha", "worktree": "mume3d-f1648", "branch": "fix/1648-bindings-keys-1224@b5cf393998", "started": "2026-12-24T18:38:26Z"}
---

# FIX.1648 — At 1280x720 the Bindings table cuts key names to 'Alt+Keypa...'
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: Client Settings, Bindings at 1280x720: keypad rows cannot be told apart.
Outcome: Full key names are readable.

## Acceptance

- Full key names are readable.

## Validation

client_columns_smoke.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.

## Independent review 2026-12-24 · b5cf393998 · Sonnet reviewer subagent

- reviewer: Sonnet reviewer subagent
- day: 2026-12-24
- sha: b5cf393998
- verdict: land
- check: client_columns_smoke
- source: subagent ae6fed55e866ef0d4
- recorded_by: 04e012fb-be8c-5c49-bc41-615bb09e7e19
