---
id: "FIX.1323"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "No fighter stands in a stairwell"}
topic_plan: "self"
fast_check: "tests/fight_wells_smoke.gd"
deep_check: "combat, rider_combat, riding, crowd, crowd_wells, group_figures, occupant_spots, room_mobs smokes and a look at 7424, 7840, 9188"
landed: "1b9b84f368aa 2026-12-22"
landed_work: "1b9b84f368aa"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["fight_wells_smoke"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "1b9b84f368aa 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-23"
---

# FIX.1323 — Fighters can stand in a stairwell: RoomOccupantsFight.fight_places() never asks about wells, and out_of_wells returns a bad point when a room's whole lattice is wells
## Goal and scope

Request: none of the user's; found by reading in the stabilization batch of 2026-12-21.
Outcome: no fighter's place lies in the well of a way up or down. One search decides it (RoomOccupantsFight.stand_by()).
A figure's walk across a well, and the player's own arrival in one (FIX.1431), are not part of it.
Depends on: FIX.1126 (batch B)
Constraints: in_well() is asked, never copied; the kept places are cleared in forget_places().

Fact and owner: figure.spot, src/runtime/world/figure_floor.gd (unchanged)

## Acceptance

- Made-up case: fighters round a target in a room with a stairwell never stand in the well, at 1, 3 and 10 fighters, on the map and from the eyes.
- A fighter that had to be moved keeps its place while that is clear, its foe has not moved away from it and the pair is not formed anew; else a clear wanted place is taken as before; else the nearest clear point round its foe, in view first.
- A floor with no place 0.6 off every well: 0.2 (the feet) will do; a floor that is all wells: the fighter stands on the player's own place, the one overlap allowed.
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

## Handoff 2026-12-22

Built on fix/1323-fighters-off-stairs-1222 @ c93b8c5937 (from prep/stabilize-b-1222), no bake. NOT RUN: every Godot test and picture (gate freeze). Red on the old code: check out src/runtime/world/room_occupants.gd, _crowd.gd, _fight.gd and _floor.gd at 43dd80cfeb and run tests/fight_wells_smoke.gd; every case but the one without wells must fail. Order built: a clear wanted place comes before the kept one, so a moved fighter goes back when its wanted place clears; by the Python copy (every sixth room) that moves those who stay by 2.06 at 95 % against 0.92 when a moved fighter always keeps its place, and 1.80 on the old code. Left: the smokes, three pictures (7424, 7840, 9188).

## Handoff 2026-12-22, second

Now @ 115bcbad1b. This replaces the order in the first handoff, on the lead's word: a moved fighter keeps its place before its wanted place is asked again (Python copy, every sixth room: those who stay move 0.92 at 95 %, mean 0.17, against 2.06 and 0.37 the other way round). The smoke has three new cases: the wanted place clears, the foe moves away, the pair is formed anew. Still NOT RUN in Godot.

## Handoff 2026-12-22, third

Now @ 1b9b84f368, after REVIEW-11 (findings 1 to 3). Finding 1: once everyone fighting the player fits the first row, one kept farther off goes to the nearest clear place at its own reach (held_or_nearer()); this is an exception to the second acceptance line. Python copy (<storage>/topics/stabilize-1221/work-1323/shrink_final.py), last one more than 3 off though a fresh layout has it at 2.2, before / after: from 3 1.8 / 0 %, from 6 10.6 / 0 %, from 10 14.2 / 0 %. Those who stay move at 95 %: joins to six then leaves 0.92 / 0.92; about ten with joins and leaves 0.96 / 0.96; two to four with joins and leaves 0.92 / 1.44 (the closing in itself). Closing in at any size made it 1.52 to 1.80, so with four or more left a moved fighter still stays far. Finding 2: rooms are read once a layout (fight_rooms); time not measured. Finding 3: a mounted left one is asked again after its foe is placed, at most three times; no test covers it. The smoke has two new cases: a shrinking fight and 30 fighters. Still open: a joiner kept far from a foe other than the player does not close in. Python tests and gdlint pass. NOT RUN: every Godot test, the gate and the three pictures (7424, 7840, 9188).

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: fight_wells_smoke
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered
