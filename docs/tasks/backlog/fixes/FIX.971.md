---
id: "FIX.971"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "arch worker"
---

# FIX.971 — Room and footprint side: the client's join ignores the bake's side letter (ground_edges 8953)
## Goal and scope

ground_edges_smoke (an old red of the map tier): "A room and a footprint stand apart only across a side a fact faces;
these do not": 8953 West of a Village (490,-71) east | space:inside-a-small-village, 2.02 apart.

Read on main 0793218f5a's world: 8953 has exits north, south and west only. Its side letters are FSFS: the bake
(bake/closed_sides.py, owner of side.letter) calls its east side an open slope, since the land does not step on 4 of 5
points (it rises 8.28 at the room's middle, 9.54 at the side, 10.30 at the footprint's middle, the village a displaced
portal whose footprint is the one land-owned cell (491,-71)). The client's GroundEdges.room_foot_gap() joins a room
and a footprint on their levels alone (2.02 > JOIN_GAP 2.0), so it draws a straight edge, a face, where the bake's
letter says slope. Two writers for one fact: whether this side is a face. Room|room sides follow the letter; the
room|foot join does not.

Owned paths: src/shared/ground/ground_edges.gd (room_meets_foot, room_foot_gap), tests/ground_edges_smoke.gd.

Fact and owner: side.letter, owner bake/closed_sides.py; the room|foot join becomes its reader.

## Acceptance

- GroundEdges' room|foot join reads the side's letter: C a straight edge, S or F one ground, eased; JOIN_GAP gone for
  that pair.
- A rule test on a made-up room and footprint both ways (letter C: straight; letter S at a gap over 2: one ground).

## Validation

ground_edges_smoke on the map; quick_gate. Client only: rides a warm package unless the gate says NEEDS BAKE.

## Decisions and evidence

- 2026-12-07, the coordinator: same class as FIX.970, accepted as root cause; taken after fix/shell-joined-floor.

## Handoff / resume

Updated: 2026-12-07 Europe/Riga
Commit: fix/ground-edges-letter
Implemented: the bake owns every world space's level (heights.json `spaces` `level`, ADR 0286) and which rooms meet a footprint as one
ground (`meets`: open side after closed_sides and the exits rule, floor within a step); GroundEdges.room_meets_foot() reads `meets` only;
open_toward() and room_foot_gap() deleted; registry rows space.ground_level, space.meets_ground. Follow-up FIX.976 (lay the level into
the land; room_planes' levels out of solve()).
Validation: quick_gate on the branch head; ground_edges_smoke and test_footprint_levels_baked wait for the package's bake
Next action: land with the next package
Blockers / unverified: none
