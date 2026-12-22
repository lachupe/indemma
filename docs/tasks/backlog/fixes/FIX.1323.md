---
id: "FIX.1323"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Big Stabilization"
verification: {"scenario": "No fighter stands in a stairwell"}
topic_plan: "self"
fast_check: "The made-up case of the acceptance as a rule test"
deep_check: "The ticket's rooms in play or a real package"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
stage: "in-progress"
branch: "fix/1323-fighters-off-stairs-1222"
worktree: "mume3d-f1131"
assignment: {"session": "509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "name": "Big Stabilization", "machine": "archalpha", "worktree": "mume3d-f1131", "branch": "fix/1323-fighters-off-stairs-1222", "started": "2026-12-22T01:33:54Z"}
---

# FIX.1323 — Fighters can stand in a stairwell: RoomOccupantsFight.fight_places() never asks about wells, and out_of_wells returns a bad point when a room's whole lattice is wells
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Made-up case: fighters round a target in a room with a stairwell never stand in the well, at 1, 3 and 10 fighters, on the map and from the eyes.
- A room whose free places are all wells puts nobody in a well: the rule for that case is stated and tested.
- Two figures never get the same place through the search.
- A crowd at rest and party places stay as they are.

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

## Evidence 2026-12-21

By reading only, not reproduced. Found by the stabilization batch of 2026-12-21; evidence and the adviser's reading in <storage>/topics/stabilize-1221/plans/FIX.1126.md and ADVICE.md. out_of_wells also does not ask who already stands on the place it picks. Split from FIX.1126 (a crowd at rest).
