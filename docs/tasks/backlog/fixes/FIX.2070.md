---
id: "FIX.2070"
kind: "fix"
status: "parked"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the acceptance lines hold in pictures of the named rooms"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2070-inner-lining-1227"
worktree: "mume3d-bf-1770"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1770", "branch": "fix/2070-inner-lining-1227", "started": "2026-12-27T18:03:18Z"}
---

# FIX.2070 — Sapo's Smial 119462: the north wall shows the street's door and its leaves from inside, though the room has no way north
## Goal and scope

Request: seen in the pictures of FIX.2030, storage/topics/bugfixing-1224b/seen-2030.png (middle picture; branch and main alike). 117713 has an unmapped door south, 119462 lies south of it and has only a way west.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 119462 shows its own plain wall to the north: no door, no leaves and no street masonry inside a room that has only a way west.
- The street 117713 keeps its door to the south, seen from outside.
- Like walls (a room that does not lead there shows the neighbour's door or plants on its inside) are counted over the map; one rule cures them.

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

## Decisions and evidence

19 sides pictured (storage/topics/bugfixing-1224b/seen-2070-sheet.png): 14 show another room's door or opening, 4 are whole, 96475 north is open to a lower hall. Rule approved 27 Dec: a roofed or underground room whose side is held by a way that does not lead to it lays its own inner face over that span; rock in caves.

## Decisions and evidence

28 Dec: dry run (4f938902f3 on daf6dd7438): 24 sides gain a lining, none lost, T0 T1 T3 T7 to T12 at 0. Rulings: a side whose twin on the same spot has a real way stays unlined (7992, 17500, 1697); a way wholly a storey above gets none; 96475 north is another class (hall side a face step over its neighbour), to be counted and ticketed. Next: squash onto fix/bugfixing-laptop-1227m, one-step 7s trial pictures before and after on the rented machine, then the gate. For the next bake (7s, 8c, 8ce, 8t).

## Decisions and evidence

28 Dec: waits for the next planned bake (7s). Branch fix/2070-inner-lining-1228 @ 1663e19d85, 87 linings on 24 sides, state and open points in storage/topics/bugfixing-1224b/2070-findings.md (bright window at 119462 north, corner posts proud on 10 sides, test_side_small red).
