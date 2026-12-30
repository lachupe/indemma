---
id: "BAKE.160"
kind: "bake"
status: "open"
priority: "P1"
area: "bake"
renamed_from: []
owner: "Bake"
verification: {"measurement": "after a changed swing in the map or by hand neither 6w nor 8s runs"}
topic_plan: "self"
fast_check: "tests/test_land_ways.py"
deep_check: "rehearsal bake with a changed swing"
stage: "in-progress"
branch: "perf/160-door-layout-1227"
worktree: "mume3d-bake160"
assignment: {"session": "29a42101-26b3-5da6-908d-7615aaec9d97", "name": "Bake", "machine": "archalpha", "worktree": "mume3d-bake160", "branch": "perf/160-door-layout-1227", "started": "2026-12-27T22:38:43Z"}
implementers: ["29a42101-26b3-5da6-908d-7615aaec9d97", "Bake"]
review: {"reviewer": "fresh reviewer", "model": "Claude Sonnet", "day": "2026-12-28", "sha": "0e199f3b2a0f", "verdict": "land", "check": ["test_land_ways.py"], "remaining": "map door edits and door_looks edits still lay out; saving not measured in a bake", "source": "<storage>/topics/bake-160-1227/review.md", "topic": {}, "recorded_by": "29a42101-26b3-5da6-908d-7615aaec9d97"}
---

# BAKE.160 — A door changed in the map or by hand lays the whole map out twice, though only its swing or name changed

## Goal and scope

Request: the user, 2026-12-21: "Small change in the code. One door swings in the other direction. [...] Code changes -> everyone after just says, OH all changed! and recalculated the whole bake." and
"So, can the step take a change detection protected (cheaply) input, only recalculate what is required."
Found by the laptop session Bake workers on 2026-12-22 while it built BAKE.103 (`<storage>/bake-review-1221/checks/layoutcuts/FINDINGS.md`, section 10).

With BAKE.103 a door that comes out of step 3 differently wakes neither `6w` nor `8s`, the two steps that lay out the map. A door that is changed in the map itself (its `exit` piece) or by a line of the
hand layer (its `entry` piece) still wakes both, and each lays out the whole map. Part of that is right: the layout asks whether an exit has a door at all (`bake/layout_py/map_buildings.py`, `space_doors.py`,
`bake/ways/kinds.py`). It does not ask for the way the door swings, or for its name.

Outcome: a change of a door's swing, name or look, in the map or by hand, lays out no map. A door that comes or goes still does.
To find out first: every field of an `exit` and an `entry` piece that the layout reads, by the record of a run and not by reading alone.
Not in scope: laying out only the rooms around a changed door (BAKE.109).

Depends on: BAKE.103. Constraints: ADR 0458 (a step takes what it reads), rules 2.1, 3.1, 4.2 and 4.4 of `docs/contracts/bake-rules.md` (no list of fields kept by hand).

Fact and owner: none changes.

## Acceptance

- After a changed swing, once in the map and once in the hand layer, `6w` and `8s` do not run; the door is right in the game's files.
- After a door added or taken away both run.
- The fields the layout reads are held by the code that hands them over, not by a list beside it.

## Validation

Named checks: `test_land_ways.py` and `test_way_seat.py`, one changed field each; the rehearsal bake with a changed swing.
Measured: seconds of a bake after one changed swing, before and after.

## Decisions and evidence

- 2026-12-22, Bake session: a ticket of its own, BAKE.103 stays as it is.

## Handoff / resume

Updated: 2026-12-22 11:33 (Europe/Berlin)
Commit: none
Implemented: nothing yet
Validation: none
Next action: after BAKE.103 has landed
Blockers / unverified: that swing and name are not read is by reading only

## Note 2026-12-27

Performance, 2026-12-27, checked by Bake in step6w.log and step8s.log of 20261226-151032-world: 6w and 8s laid the whole map out (59.7 and 43.0 s of CPU) to decide 5 of 30,057 rooms; the way ends are per room (BAKE.183), the layout before them is not. First prove which land and exit fields the layout reads, then skip it when none changed. Gains only on small edits: the other recent runs decided every room for changed code.

## Independent review 2026-12-28 · 0e199f3b2a0f · fresh reviewer

- reviewer: fresh reviewer
- model: Claude Sonnet
- day: 2026-12-28
- sha: 0e199f3b2a0f
- verdict: land
- check: test_land_ways.py
- remaining: map door edits and door_looks edits still lay out; saving not measured in a bake
- source: <storage>/topics/bake-160-1227/review.md
- recorded_by: 29a42101-26b3-5da6-908d-7615aaec9d97

## Note 2026-12-30

2026-12-30: merged on origin/land/bake-improve-1230 (joined branch for the next shared bake); the 11 covering cave and layout test modules pass; no gate and no bake yet.

## Note 2026-12-30

2026-12-30: merged with main on perf/bake-160-1230 @ a98c22316a and on land/bake-join-1230. It wakes about 20 steps; the earlier audit said none. It goes with the next bake, which runs every Python step anyway (numpy 2.6.0).
