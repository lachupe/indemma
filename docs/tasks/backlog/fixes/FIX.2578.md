---
id: "FIX.2578"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2578 — A small whole house's flat ceiling is as wide as its room cell and sticks out through the walls, seen from the street in first person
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

## Cause 2027-01-02

Seen at 9557 and 17233 (storage/house-wave3-look/main-c625f2ff3c-b/abode-9557-1-approach.png, store-17233-1-approach.png): a slab with beams at the height of the eaves, wider than the house. Likely cause, from the code: RoomCeiling.build() makes the flat ceiling for the room's whole cell and never asks WholeHouse.stands_on(), as the floor does (HouseInside.floor_within). 38 of the 62 whole houses are small and have a flat ceiling; it shows where the house stands in the same frame as the street. Wanted: the ceiling and its beams end at the house's body; a test over all small houses. No bake.
