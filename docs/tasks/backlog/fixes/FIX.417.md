---
id: "FIX.417"
kind: "fix"
status: "done"
priority: "P2"
area: "geometry/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-11-10"
---

# FIX.417 — Rivendell-style walls of rooms wider than one cell stand off the shared stretch of the side (114 edges, e.g. 8037 south / 8040 north)
## Goal and scope

Where a room is wider than one map cell (several Rivendell halls), the wall the bake lays along a whole side of its frame stands
out from the stretch the two rooms actually share: the wall runs past the doorway's neighbour or stands in front of it, instead of
on the shared part of the side. 19 such walls, 114 edges, e.g. 8037 south / 8040 north.

## Acceptance

- A frame's side wall stands only on the stretch the two rooms share; past it the side is the room's own wall or open, by the side's rule.
- A rule test on a synthetic two-cell room beside a one-cell room (bake side tests).

## Validation

The edge bake's census before/after (the 114 edges); an off-screen picture of 8037 south.

## Decisions and evidence

Found by P2.2 during FEAT.67 S4 (storage/laptop-channel/FROM-LAPTOP.md, "PLEASE LAND feat/67-s4 2ad4ea85f", 2026-11-09); not fixed in that branch.

## Cause and fix (FEAT.67 small-faults S1, 2026-11-09)

Cause: every bake step read an edge's line as room a's whole side (coarse_bodies.corners_of() in side_pieces.geo_of(), segments(), the
plan's entrance point and run). The edge table keys a way by its two rooms, so a hall three cells wide with one room under its west cell had
its kit wall and doorway laid along all three cells, the gate in the middle cell where no room is across (Rivendell 8037 south: the gate
stood a cell east of 8040, the wall ran on over 8038's own wall). Cutting the wall alone (S4b B6) moved nothing else: the entrance stayed at the
whole side's middle (T7) and the door's leaf at the side's middle of both rooms.

Fix: one reading of an edge's line, coarse_bodies.stretch_of(): the stretch the two rooms share (a's side where b is not on that line: no room
across, a long way). Every step reads it: side_pieces.geo_of(), side_bodies.geo_of(), segments() and the twin lookup, the plan's entrance point,
its jitter and its runs (side_compose), side_kits.lone_face() (keeps the pair's stretch). The rest of a wider room's side, where no edge stands,
is that room's own wall or course by the side's rule, as a side with no way: side_frames.rests(), a pseudo side "rest:<side>/<room>#<i>" with
the room's face facts (SidePieces.is_rest(), shown with its room). Each face's entrance `along` is measured from its own room's side middle
(side_compose.along_of(); the `entrances` row's sixth column for room b, after FEAT.217's look where it differs; SidePieces.entrance_of()). T7 (side_checks
.entrance_off()) fails an entrance off its edge's stretch or a face's along measured from another side. Ways coming in through one side from
rooms elsewhere (2094, 41092, 60814 west, 11595 east; S4c C2's "one side met by two ways"): now split; the side has one face laid (the pair's kit
doorway there, else the first split way's face), side_portals.ways_on()/frames_face(); the old guard (shared_sides) is removed.
Rules: tests/test_side_stretch.py, test_side_portals (two split ways, a pair's doorway). The edge bake is unchanged.

Census (scratch over the store's edges, main bc9d78aa9 vs this branch): laid frame edges longer than the stretch their rooms share, same
storey: 30 -> 0 (24 long ways with no shared stretch keep a's side, by rule); one stretch laid by two edges in a frame: 61 -> 49 (13 gone,
among them 8037 south / 8038 north; 1 new: 2091's way face through 2093's west wall, a long way through a room, the pre-existing class of
neighbours' back-to-back closed sides, 48 left); 48 rests laid; 4 keys newly laid (2091 east, 60814 west, 41088 east faces; 11568:south|11571:north,
freed from 11567's whole-side wall), none lost; 213 keys changed; side pass failures 0, listing unchanged (unlisted 0). The B6 note's 114 was
counted on its own scratch and is not reproduced by this definition.

## Handoff / resume

Updated: 2026-11-09 CET
Commit: see branch fix/67-small-faults
Implemented: stretch_of, rests, per-face along, T7 entrance_off, shared-side ways split
Validation: unit tests green; scratch side pass failures 0; smokes and captures: see the commit's report
Next action: lands with the small-faults block; needs the landing's bake (side pieces), not the edge bake
Blockers / unverified: the neighbours' back-to-back closed sides (48 in frames) are another class, not this ticket

Closed 2026-11-10 (follow-up session; the coordinator, from the Fable review of 2026-11-11, findings 11-12): landed on main (b75047637, \"Wide rooms get their walls\"). The user's in-game look is still welcome; a new report reopens it.
