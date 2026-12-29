---
id: "FIX.848"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
user_word: {"quote": "If the ticket is old, before the cave reshaping or during it - close.", "day": "2026-12-29", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-29"
---

# FIX.848 — A steep way whose notch could only cut through a room's floor stays steep: give it a ramp or move the way
## Goal and scope

bake/side_land.py grades every walked way across a side; a way the stands block is notched into its two rooms' stands. Since
fix/notch-core (2026-12-03, the doors package's ground seam 98046) a notch never lets a room's core go (cores_mask(): the core is where
the floor stands), so a way that could only be graded through a floor keeps its steep land: on the doors rebake, side land's
steep_after went 75 -> 93 of 24,531 ways. Those 18 need another answer than a cut through a floor: a ramp or treads beside the core, the
way moved along its side, or a reading that the way is a climb (no walk to grade).

Fact and owner: room.floor (owner bake/story.py; this ticket sits under it, FIX.365): a floor's core is never cut. The ways: bake/side_land.py.

## Acceptance

- Every walked way side land leaves steep has a reason another stage answers (a ramp, treads, the way moved, a climb), listed; none
  is a cut into a room's core (ground census floor_seams() unchanged or better).
- side land's steep_after back to its count before fix/notch-core (75) or lower, without a core cut.

## Validation

tests/test_side_land.py for the rule; a planes replay on a release run (the replay_planes.py harness in the storage scratch folder `tmp` + `redhorn`) reading
planes_faces.json joined.side_land steep_after and bake/ground_census.py floor_seams() before and after.

## Decisions and evidence

- The coordinator, 2026-12-03: "a notch that can only cut through a floor needs another answer: a ramp, or the way moved", P2 under
  the room.floor row.
- Evidence: the doors rebake run 20261203-120746-release-land, planes replayed with fix/notch-core: seams 9 -> 6, steep ways 75 -> 93.

## State 2026-12-17 (old bugs batch 17): still open, measured on today's bake

Today's release bake (2026-12-17 14:04, stage 7 planes_faces.json joined.side_land) reads steep_after 97 of 24,526 walked ways (steep_before
288): by kind made:steep:held 6, water:steep:held 1, wild:steep:held 15 (22 held, where a stand or a core blocks the grade), and
made 11 + water 23 + wild 41 steep:far (75, too far apart for the slope's reach). cores_mask() still keeps every floor's core, so the
held ones are this record's class; the count is over the 75 of before fix/notch-core. Not attempted in this batch: the answer (treads
beside the core as side_land's `steps` lay down a high bank, the way moved along its side, or a climb reading) is a bake design for the
ways' owner, and its proof is a planes replay of a release run (ADR 0140: no worker bake). Next: the Bake reshaping track (ways files go
there) lists the 22 held ways with their rooms from a replay (`still_steep`/`steep_pairs` are in the replay's report, not in the stage
copy), picks the answer per class and holds steep_after to <= 75 with ground_census floor_seams() unchanged.

## Root causes, 2026-12-25 (stage 1, by reading and pure functions, no pictures yet)

74 steep ways found on the final land (the bake reports 79 and stores no names). A: 2 have a stair drawn, no fault. B: 9 where the line's end climbs the foot of a wall or drop, not a floor difference. C: 6 uneven ground between floors within 2. D: 12 floors 2 to 6 apart, 16292's floor is wrong at its source. E: 19 floors 6 or more apart and the words tell a climb. F: 7 water banks, no climb word. G: 19 hills, no climb word, 9 of them on a hand's floor. 13 ways of D to G are barely over the limit, no fault. Root: a floor's core may not be cut and the run between the two cores is too short to grade. Next: pictures of 114315 111461 16292 98043 7068 6978, then B, C and 16292; E and F need the user's word on drawn climbs. Full list: storage/topics/bugfixing-1224b/848-findings.md.

## Closed as old 2026-12-29

Closed by the user's rule for faults reported before or during the cave reshaping (up to 26 Dec), not because a cure was proven. Not done: causes listed in the ticket uncured. A fault seen again becomes a new ticket.

## Closed by the user, 2026-12-29

> If the ticket is old, before the cave reshaping or during it - close.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
