---
id: "FIX.2577"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2577 — The Beorning log house 9557 has no north wall in the game: you see out through it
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

Seen in two separate captures of main c625f2ff3c (storage/house-wave3-look/main-c625f2ff3c/abode-9557-4-door.png, main-c625f2ff3c-b/abode-9557-3-inside.png). The plan holds the whole north wall. In the baked side_pieces.bin the side 9557:north| has no pieces; the shared line is laid under 9559:south|. SideKitDraw hangs a whole house's wall on its own side record (WholeHouse.faces_on(edge) looks only at the rooms the edge names), so nothing is poured. Census of the 62 whole houses: the only closed side like this. Wanted: the game pours the side also when the line beside it carries the record, with a test that every closed side of every whole house is poured. No bake.
