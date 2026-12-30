---
id: "BAKE.192"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {}
---

# BAKE.192 — room_changes.py misses every ring piece: a changed town wall is reported as no change
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## Note 2026-12-25

Found 2026-12-24 after nb1233: the edge key ring:town/ROOM#N is not a key of the room, so tools/room_changes.py misses all ring pieces (city walls, gates). FIX.1574 (Tharbad gate tower, z -0.25 to -0.38) was reported UNCHANGED although it had moved. Outcome: a ring piece counts for the rooms it stands beside. A test on a made-up ring.

## Audit 2026-12-30

The stated cause is wrong: side_key.rooms_of() already gives the room a ring piece's key names. fix/bake-tools-1230 @ 109b50a19b adds only a guard test. Still open: the neighbouring rooms of a ring piece get no line, and the miss seen for FIX.1574 on 12-24 is unexplained.
