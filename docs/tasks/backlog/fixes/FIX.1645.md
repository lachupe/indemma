---
id: "FIX.1645"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "It asks again when free, or says how to retry."}
worker_size: "small"
topic_plan: "self"
fast_check: "a smoke of the reported case"
deep_check: "the stand-in play test"
---

# FIX.1645 — Guild window stays on 'refused: busy' when opened right after Info
## Goal and scope

Request: the user, 2026-12-24: "Keep working on testing and fixing"; found on the stand-in MUME at e37341fe08.
Seen: Click Info, then Guild at once: unchanged 14 s later. Reproduced three times on the stand-in.
Outcome: It asks again when free, or says how to retry.

## Acceptance

- It asks again when free, or says how to retry.

## Validation

A smoke of the reported case, then the stand-in play test.

## Decisions and evidence

Pictures and notes: storage/play-testing-1224/findings.md.
