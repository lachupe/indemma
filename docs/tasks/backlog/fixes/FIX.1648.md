---
id: "FIX.1648"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Full key names are readable."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
---

# FIX.1648 — At 1280x720 the Bindings table cuts key names to 'Alt+Keypa...'
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: Client Settings, Bindings at 1280x720: keypad rows cannot be told apart.
Outcome: Full key names are readable.

## Acceptance

- Full key names are readable.

## Validation

A smoke of the reported case, then the stand-in play test.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.
