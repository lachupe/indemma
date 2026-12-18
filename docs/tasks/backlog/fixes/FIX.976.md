---
id: "FIX.976"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.976 — Lay a world footprint's level into the land so the side measure sees it
## Goal and scope

FIX.971 (ADR 0286) gives every world footprint a level (heights.json `spaces` `level`) and decides which rooms meet it as one ground
(`meets`). The land under a footprint is still the land the bake solved without that level, so closed_sides measures a room's side
toward a footprint against land the footprint does not stand on. Where rule 3 (open rooms disagree) leaves an open room more than a
step off the level (planes_faces.json `footprint_levels.left_off`, 13 footprints on the 2026-12-07 map), the room keeps an open
letter yet does not meet the footprint, and the player sees a seam with no face between them.

Lay the footprint's level into the land (the fine stamp, before closed_sides) so the side measure sees the step and closes or opens
the side by the land's own rule.

Owned paths: bake/footprint_levels.py, the fine stamp stage, bake/closed_sides.py.

Fact and owner: space.ground_level, space.meets_ground (bake/footprint_levels.py)

Also in this ticket: hand room_planes' levels out of solve()'s result instead of the LEVELS global
(tools/room_planes.py:space_levels reads the global; footprint_levels.stage takes them from there).

## Acceptance

- `footprint_levels.left_off` is empty on the whole map: every open room beside a footprint stands within a step of its level, or
  its side toward the footprint is closed by closed_sides.
- room_planes' levels reach footprint_levels as a value of solve()'s result; no module global is read.

## Validation

tests/test_footprint_levels.py rule tests; tests/test_footprint_levels_baked.py on the package's bake; tools/quick_gate.sh.

## Decisions and evidence

- Design question (the Bake reshaping coordinator, 2026-12-07): once the level is laid into the land, the level and the side letters
  become circular: the level changes the land the letter is measured on, and footprint_levels decides the level from the final
  letters ("the FINAL letter wins": a level is decided from what the finished stage says about the sides). The order is decided here,
  before any code.

Follow-up of FIX.971 review (Bake reshaping coordinator, 2026-12-07): the meets rule stays the bake's; the seam case is real until
the level is in the land.

## Handoff / resume

Updated: 2026-12-17
Commit: none for the first acceptance line; the second is on main
Implemented: room_planes' levels reach footprint_levels from solve()'s result (bake/planes/planes_faces_stage.py takes them from it; no module global is read)
Validation: none for left_off
Next action: decide the order question below, then lay the level into the fine stamp
Blockers / unverified: the order decision; a bake to judge

## Old bugs check 2026-12-17

The second acceptance line is done: planes_faces_stage.py takes the levels from solve()'s result. The first is still
real: the current bake's planes_faces.json `footprint_levels.left_off` holds 12 footprints (among them
a-shabby-stone-well at 21260, 21261 and 21266, entrance-to-the-ruins, in-a-cramped-tunnel at 16353, 16361 and 16439,
and house-7360 at 7371). No code was started: the recorded design question comes first.

## Question: the order of the footprint level and the side letters

Laid into the land, the level changes the land the letters are measured on, while footprint_levels decides the level
from the final letters. Options:

1. (recommended) Decide each footprint's level once, from the letters before the stamp; stamp it; then closed_sides
   measures the stamped land and its letters are final. footprint_levels only reads them for `meets` and `left_off`,
   and never moves the level again. One pass, no loop; a level differs from today's where the stamped land changes a
   letter rule 3 used.
2. Keep "the final letter wins": stamp, measure, decide again, until the levels stop changing. Exact, but it is a loop
   whose end is not proved, and a bound on it would be a clamp.
3. No stamp: closed_sides closes a room's side toward a footprint whenever the room stands more than a step off the
   level. Smallest change, but the player sees a face where today there is a seam and the land itself stays unlaid.

## Reconciled 2026-12-18 (Stabilize)

Parked 2026-12-18: the closed_sides/left_off measure must change before it rides; branch fix/976-level-once-1217 @ 5726e16300
(round 5). Its own probe expects 41-51 footprints left_off after a bake, so tests/test_footprint_levels_baked.py would turn a bake red.
The coordinator keeps it out of every package. Status open, no stage. Orga's stopped attempt: <storage>/tmp/fix976b.
