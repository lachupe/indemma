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

Updated: 2026-12-07
Commit: none
Implemented: none
Validation: none
Next action: design the stamp step (where the fine stamp takes a footprint level)
Blockers / unverified: lands after FIX.971
