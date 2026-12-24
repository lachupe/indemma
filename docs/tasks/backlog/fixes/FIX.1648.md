---
id: "FIX.1648"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Full key names are readable."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "Online testing", "play testing"]
landed: "5c6792635dd9 2026-12-24"
landed_work: "74a5094e4f5c"
review: {"reviewer": "Sonnet reviewer subagent", "day": "2026-12-24", "sha": "b5cf393998", "verdict": "land", "check": ["client_columns_smoke"], "source": "subagent ae6fed55e866ef0d4", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "landed": "5c6792635dd9 2026-12-24"}
closed: "2026-12-24"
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
