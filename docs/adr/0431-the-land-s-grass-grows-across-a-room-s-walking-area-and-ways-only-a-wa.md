# 0431 — The land's grass grows across a room's walking area and ways; only a walled room's door keeps it off
Status: accepted, revised in part by 0447
Date: 2026-12-19   Decided by: the user (the FIX.1119 goal and acceptance; applied by a worker, judged at acceptance)
Tags: dial, land-cover   Tickets: FIX.1119

## Evidence
FIX.1119, the user on the square grass at Far Downs (2043): "I'd like it to change" (2026-12-12); acceptance of ADR 0339's fix
(2026-12-16): "obviously still in blocks". The ticket's goal: no grid in the grass of open country.

## Context
ADR 0339 let grass up to 0.3 stand thinned on a room's ways, but kept the land's tall grass (0.5 to 0.9) and the fine grass's
upper half off every room's walking area and ways. In open country each room has a way from its middle to every exit, so the
ways of neighbouring rooms join into straight lanes along every row and column of cells: the tall grass still stood only in the
squares between, a grid over the whole field. Any height or share cut along the ways draws the room grid into the land's grass.

## Decision
- The land's grass (CoverPlan's near grass: `fine_grass`, `fine_tall` and their kinds) is ground, not a piece set in a room: it
  grows across a room's walking area and ways at the height and share it has on open land.
- It keeps off a walled room's door only (`ActiveArea.grows()`, beside `allows()` in the one owner, facts row
  `dressing.player_area`).
- Every other piece keeps ADR 0315 and 0339: nothing over 0.3 on the area or a way, low pieces thinned there.

## Why
The user's: the grid of grass blocks is to go. Grass is walked through; the player's area stays free of trees, rocks and shrubs.

## Consequences
- Refines ADR 0339 (its first point no longer holds for the land's grass) and ADR 0315 decision 1, second point.
- Judged by `tests/cover_plan_smoke.gd` check_clear (an open room's area and ways leave the land's grass as it grows; none at a
  walled room's door) and `tests/active_area_smoke.gd`.
- [0447](0447-standing-grain-reaches-knee-height-on-open-walking-areas-and-ways.md) revises the other-piece clause for standing grain on outdoor walks.
- Open: the land's other ground cover (heath, marsh blades, weeds) and a field's crops still take `allows()`, so a wide heath may
  still show lanes; a ticket if seen.

## Sources
FIX.1119; src/shared/rooms/active_area.gd; src/runtime/world/cover_plan.gd.
