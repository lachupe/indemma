---
id: "FIX.1647"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Online testing"
verification: {"scenario": "The same header as before the drop."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
review: {"reviewer": "Opus reviewer subagent", "day": "2026-12-24", "sha": "df46e1acc9", "verdict": "land", "check": ["reconnect_header_smoke"], "source": "subagent a879cc9f0f021d2ae", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19"}
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "Online testing", "play testing"]
stage: "baking"
branch: "fix/1647-reconnect-header-1224@df46e1acc9"
worktree: "mume3d-f1647"
stage_note: "package wide1224b"
assignment: {"session": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "name": "Online testing", "machine": "archalpha", "worktree": "mume3d-f1647", "branch": "fix/1647-reconnect-header-1224@df46e1acc9", "started": "2026-12-24T12:55:41Z"}
---

# FIX.1647 — After a reconnect the room header loses the room number and copy button until a move
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: world drop-link, Play online, log in, wait 20 s. Reproduced twice on the stand-in.
Outcome: The same header as before the drop.

## Acceptance

- The same header as before the drop.

## Validation

reconnect_header_smoke.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.

## Independent review 2026-12-24 · df46e1acc9 · Opus reviewer subagent

- reviewer: Opus reviewer subagent
- day: 2026-12-24
- sha: df46e1acc9
- verdict: land
- check: reconnect_header_smoke
- source: subagent a879cc9f0f021d2ae
- recorded_by: 04e012fb-be8c-5c49-bc41-615bb09e7e19
