---
id: "FIX.1644"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each automatic command gets its own reply."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
implementers: ["04e012fb-be8c-5c49-bc41-615bb09e7e19", "Online testing", "play testing"]
landed: "d4af6d20cb06 2026-12-24"
landed_work: "d4af6d20cb06"
review: {"reviewer": "Opus reviewer subagent", "day": "2026-12-24", "sha": "d4af6d20cb", "verdict": "land", "check": ["quiet_looks_smoke"], "source": "subagent afc53b4a392a7841e, second report", "topic": {}, "recorded_by": "04e012fb-be8c-5c49-bc41-615bb09e7e19", "landed": "d4af6d20cb06 2026-12-24"}
closed: "2026-12-24"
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
