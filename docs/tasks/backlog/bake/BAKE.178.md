---
id: "BAKE.178"
kind: "bake"
status: "done"
priority: "P3"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "way_object_rows_smoke visits every gate_models key without sampling and asserts the row made"}
topic_plan: "self"
fast_check: "way_object_rows_smoke"
deep_check: "quick gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "8d8984495c88 2026-12-27"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "b32136880b8d", "verdict": "land", "check": ["way_object_rows_smoke"], "remaining": "none", "source": "storage/topics/bugfixing-1224b/review-independent-1742.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "8d8984495c88 2026-12-27"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.178 — way_object_rows_smoke samples rows; gate_models may go untested
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- way_object_rows_smoke visits every gate_models key present in the rows, without sampling.
- It asserts the made row's own result and turns red when the production line is broken.
- It is no slower than before.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Cause and acceptance

Cause: tests/way_object_rows_smoke.gd walks SAMPLE 200 rows (step floor(n/200), ~line 83); the edge 3373:north|3855:south (the three gate_models keys of data/house_kit/bree_crowns.json) is reached only if its index is hit and it is a secret way. 'Gate counted' is asserted nowhere, and the expectation is computed from way.row, the input production draws from. Acceptance: the smoke visits every key of gate_models present in the rows without sampling, asserts make(row, face with lift_frame).row has leaf.kind portcullis and the other face none, and fails when a key is not found. structure_dial_smoke door_rule stays the guard for portal_gate itself. Source: checks/morning/REVIEW-FIXES.md (FIX.1528 weakness 1). Related: FIX.1528.

## Independent review 2026-12-25 · b32136880b8d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b32136880b8d
- verdict: land
- check: way_object_rows_smoke
- remaining: none
- source: storage/topics/bugfixing-1224b/review-independent-1742.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
