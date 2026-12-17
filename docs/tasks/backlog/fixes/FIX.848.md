---
id: "FIX.848"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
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
