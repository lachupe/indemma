---
id: "FIX.1644"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Online testing"
verification: {"scenario": "Each automatic command gets its own reply."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
review: {"reviewer": "Opus reviewer subagent", "day": "2026-12-24", "sha": "d4af6d20cb", "verdict": "land", "check": ["quiet_looks_smoke"], "source": "subagent afc53b4a392a7841e, second report", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19"}
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "Online testing", "play testing"]
stage: "baking"
branch: "fix/1644-auto-reply-1224@d4af6d20cb"
worktree: "mume3d-f1644"
stage_note: "package wide1224"
assignment: {"session": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "name": "Online testing", "machine": "archalpha", "worktree": "mume3d-f1644", "branch": "fix/1644-auto-reply-1224@d4af6d20cb", "started": "2026-12-24T12:37:05Z"}
---

# FIX.1644 — An automatic equipment request right after prac takes the practice table as its reply
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: check windows on the stand-in: Inventory stays 'Contents not loaded' with 'Refresh waits: <last practice row>'; intermittent. Evidence storage/play-server/20261224-122731-check-1592604/wire.jsonl.
Outcome: Each automatic command gets its own reply.

## Acceptance

- Each automatic command gets its own reply.

## Validation

auto_gate_smoke (the_reads) and quiet_looks_smoke.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.

## Independent review 2026-12-24 · d4af6d20cb · Opus reviewer subagent

- reviewer: Opus reviewer subagent
- day: 2026-12-24
- sha: d4af6d20cb
- verdict: land
- check: quiet_looks_smoke
- source: subagent afc53b4a392a7841e, second report
- recorded_by: 04e012fb-be8c-5c49-bc41-615bb09e7e19
