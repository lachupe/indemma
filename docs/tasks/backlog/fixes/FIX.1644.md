---
id: "FIX.1644"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Each automatic command gets its own reply."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
---

# FIX.1644 — An automatic equipment request right after prac takes the practice table as its reply
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: check windows on the stand-in: Inventory stays 'Contents not loaded' with 'Refresh waits: <last practice row>'; intermittent. Evidence storage/play-server/20261224-122731-check-1592604/wire.jsonl.
Outcome: Each automatic command gets its own reply.

## Acceptance

- Each automatic command gets its own reply.

## Validation

A smoke of the reported case, then the stand-in play test.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.
