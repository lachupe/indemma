---
id: "FIX.1647"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The same header as before the drop."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
---

# FIX.1647 — After a reconnect the room header loses the room number and copy button until a move
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: world drop-link, Play online, log in, wait 20 s. Reproduced twice on the stand-in.
Outcome: The same header as before the drop.

## Acceptance

- The same header as before the drop.

## Validation

A smoke of the reported case, then the stand-in play test.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.
