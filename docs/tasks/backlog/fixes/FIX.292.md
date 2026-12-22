---
id: "FIX.292"
kind: "fix"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "FIX.292"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.292 — Ways up and down lead toward the room they connect to, in the land's look (5706 Forest under the Ridge)
## Goal and scope

The user, 2026-10-25, with a screenshot at 5706 Forest under the Ridge (326,-75, FOREST), whose way up leads to 5705 Among
the Ruins (325,-75, HILLS), the cell right beside it on the west; the way up stood as a flight of dressed white stone on its own
south of the ridge, leading nowhere near 5705:

"Why use this stair model here? And then, even if use this model - why not connect it to the up room, right next to it? I
think up exits should always try to lead to the room they are connected to."

Two rules (classes, a census of the whole map before and after: tools/ways_toward_census.gd):

1. **Direction.** A way up or down to a room beside its room runs toward that room.
   - Why 5706's did not: a hand's place (the user, 2026-10-07, docs/tasks/mapedit-block-2026-10-07 item 1: "The UP exit should
     be moved to the S W corner of the room, so that it is closer to the actual room it leads to"; layout_hand.json's
     `place` {"exit:up": {"at": [-6.2, -5.0]}}, and 5705's down at its east side) made before the ways over the ground (GroundWays,
     2026-10-17). RoomLayout.placed_ways() lets no hand's place be a way over the ground, so it stayed a stairwell at that
     point, turned as the "toward" rule turns one against a side (along the west wall, its head to the south). Not MAPEDIT.16
     nor the move of 5704 into 5705 (2026-10-08): 5705's cell and the pair's frame are as they were.
   - Now (RoomLayout.hand_toward()): a hand's place that is only a point, on the side facing the far room (a hand that moved
     the way toward its room), yields to the way over the ground, which starts at that edge and lands at the far room's;
     a hand's facing, model or anything more keeps the hand's stairwell.
   - And (RoomLayout.run_toward()): a stairwell in the room to a room beside it that runs away from that room is turned half
     round (its footprint the same rectangle).
2. **Look.** RoomWays.worked() cut a slope as stone steps (a stair model, the dressed white flight) wherever either end's words
   said "ruins" (WORKED_WORDS): 5705 Among the Ruins. Now RUIN_WORDS count only for an end of built ground; on natural land
   (FOREST, HILLS, MOUNTAINS, FIELD, BRUSH, SHALLOW) a slope to ruins is the land's way (rock: a scramble or rock steps, a
   trodden path over the ground), as 5706's words say ("The slope to the west is much steeper and covered with green moss and
   climbing pines"). Steps, stairs, carved or cut in the words, a road, a town or a building keep their stone steps.

Client side: RoomLayout plans the ways at load (GroundWays reads the shipped land); nothing for the bake.

## Census (adra.xml, shipped layers; tools/ways_toward_census.gd)

| | before | after |
|---|---|---|
| ways to a room beside (not stacked) | 1428 | 1428 |
| over the ground, toward the far room | 1394 | 1398 |
| stairwells in the room | 31 | 29 |
| of those, running away from the far room | 3 (5706 up, 60828 down, 60837 down) | 0 |
| of those, ending more than 0.6 cell from the far room | 11 | 11 |
| hand-placed stairwells among them | 2 (5706 up, 5705 down) | 0 |
| slopes cut as stone steps between natural land | 20 | 15 |

The 11 short ones are rooms two or three cells apart, or pairs whose ground way was not planned (too steep, a deck), placed
against the side facing the far room (14537, 37395, 37421, 37427, 60828, 60829, 60837, 102600, 111539, 111540, 120058): their
heads are at their room's side. The 15 stone slopes left say steps or carved, or are roads (FIX.290): 6517, 7807/7808,
7809/7812, 9601/9606, 13281/13282, 13288/13294, 111885 and others.

## Acceptance

- 5706's way up runs over the ground from its west edge up to 5705, in the land's look (no dressed stone flight).
- No stairwell to a room beside runs away from it (census "away" 0).
- The user's look.

## Validation

- tests/ways_toward_smoke.gd (new, map tier): 5706 up over the ground, not worked, not stone; hand_toward()'s rule; the away
  rooms run toward their far rooms.
- tools/ways_toward_census.gd (headless): the numbers above.
- `GATE_JOBS=2 tools/quick_gate.sh` (see the hand-off). The map tier was not run (the machine was busy with a trial bake).

## Handoff / resume

Updated: 2026-10-25
Commit: branch `fix/ways-toward-target`
Next action: the user's look at 5706; the map tier when the machine is free (stairs_smoke, way_placement_smoke,
ground_ways smokes read the places).
Blockers / unverified: no capture taken (the machine was busy); the map tier.
Undo: revert the branch (RoomLayout.hand_toward()/run_toward() and their two uses, RoomWays.RUIN_WORDS/NATURAL_LAND in worked()).

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
