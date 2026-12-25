# 0551 — The flat ground reaches out to every front stair
Status: accepted
Date: 2026-12-25   Decided by: the user
Tags: bake, ways   Tickets: FIX.1675

Note: revises the bounds of 0497. That a front stair never moves once it is placed stays.

## Evidence
Asked on 2026-12-25 with pictures whether the flat ground should reach out to the stair or the stair move inward to the flat ground.
The user, 2026-12-25: "2 yes", to the recommended choice: the ground reaches out to the stair, the stair stays.

## Context
The stairs are placed by the room's exact rectangle, the flat ground is made from the block of land points under it. A stair near a
corner so stood past every flat ground its room could make: in 307 rooms the stair's opening or foot lay on the slope.

## Decision
- The room's flat core reaches out to every front stair, not only to one at a face: on each side the stair stands past, out to the stair
  plus the footing margin, the reach itself at most `STAIR_GROW_MOST` points past the core
  (past the reach of the stair at a face, where there is one). The block bound widens to that core.
- It never goes onto another room's core, a water room's block or the ground a gem's bed holds, and never across a side that carries a
  face, except the side a stair at a face stands past (0497).
- The land under the added points lies within a step of the room's floor (`STEP_MAX`). Only the points a stair at a face reaches are
  not asked, as in 0497.
- A room whose stair cannot be reached within these bounds stays as it is and is listed (`front_stairs_unheld`). No bound is loosened
  for it, and the stair is not moved.

## Why
Moving the stair changes the way's other end, the arrival and the floors of the storey. Widening the flat ground changes only land that
lies within a step of the floor. One rule for all stairs replaces two.

## Consequences
- Counted on the bake of 2026-12-25: 169 rooms hold their front stairs (23 before), 146 cores grow by at most 5 points a side, 155 stay
  unheld (land too steep, another room, a face or water). The stairs at a face give the same result as before.
- Checked by tests/test_front_stair_plates.py; the row `plate.front_stair` in docs/contracts/facts.json.

## Alternatives considered
- Moving the stair inward to the flat ground: refused by the user.
- A second round over the rooms left: holds none more.

## Replaces
Nothing; 0497 stays for the stair's place and the stair at a face.
