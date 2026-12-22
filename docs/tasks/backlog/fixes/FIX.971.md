---
id: "FIX.971"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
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

Updated: 2026-12-07
Commit: fix/ground-edges-letter c53be741c4, landed in 9c186b2af7 (package nb1207e)
Implemented: the bake owns every world space's level and its `meets` list (ADR 0286); the game reads only them
Validation on 9c186b2af7: test_footprint_levels_baked passed (unlevelled none); 0 rooms of any `meets` are raised past
MapElevation.SAME (Godot probe, 676 entries in 305 spaces); ground_edges_smoke RED: one room|foot seam, (446, -42, 0) north
123122|space:the-tunnel-under-trail-end gap 0.01: an order fault, levels() read the side letters before closed_sides and the exits
rule (123122 open north, rule "front open" 124.96, then a cliff). By rule: room 316, miniature 147, front open 293, open nearest the
front floor 11, open agree 9, land at the front Portal 2, open nearest the front Portal 1, faces agree 1; left_off 10.
Next action: fix/footprint-levels-final-letters: footprint_levels.stage() after closed_sides.stage() and side_record.apply_map(), levels
and meets on the final letters (the Bake reshaping coordinator, 2026-12-07); expected after the bake: front open 279, faces 7 (tunnel
about 132.0, cave-4 about 42.5), left_off 13, ground_edges_smoke green
Blockers / unverified: none

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: landed 9c186b2af7: c53be741c4, 6b48ab1c0d, 59e7e774a8 (bake owns meets).
