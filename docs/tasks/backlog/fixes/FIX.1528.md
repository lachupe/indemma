---
id: "FIX.1528"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "way_object_rows_smoke green in a landing gate, the portcullis of 3373 north and 3855 south counted"}
topic_plan: "self"
fast_check: "tests/way_object_rows_smoke.gd"
deep_check: "the landing gate; a change of the test alone needs no more"
---

# FIX.1528 — way_object_rows_smoke reads a gate's row without the portcullis the game hangs there (3373 north, 3855 south)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- way_object_rows_smoke is green with the gates of 3373 north and 3855 south, whose row it reads with the portcullis the game hangs there.

## Validation

Test-only: `way_object_rows_smoke`.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
