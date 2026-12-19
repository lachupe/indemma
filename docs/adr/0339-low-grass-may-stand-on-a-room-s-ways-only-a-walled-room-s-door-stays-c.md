# 0339 — Low grass may stand on a room's ways; only a walled room's door stays clear
Status: accepted, revised in part by 0431
Date: 2026-12-12   Decided by: the user
Tags: dial, land-cover, perf   Tickets: FIX.1119

## The user's words
On the square grass pattern at Far Downs (2043): "strange square pattern. this is new", then "I didnt notice the grid, i guess.
I'd like it to change". Asked how (ADR 0315 kept grass up to 0.3 off every way; in open country each room's ways run from its
middle to each exit, so the land got straight bare lanes through every cell and tall grass only in the squares between), the
user chose "Low grass everywhere": grass up to 0.3 may stand on ways too, thinned like the walking area; only doors stay clear.

## Decision
Refines [ADR 0315](0315-a-room-s-walking-area-ways-and-doors-stay-open-at-every-preset-each-pr.md) decision 1, second point:
- On a room's ways, as on its walking area, nothing taller than `ActiveArea.LOW` stands, and low pieces (grass, flowers, small
  stones up to 0.3) stand at the thinned share (`ActiveArea.low_kept()`).
- Nothing at all stands at a door: the door end of a way in a walled room (`ActiveArea.inside()`); an open room's exit is open
  land, not a door.
- The rule stays one decision, `ActiveArea.allows()` (facts row `dressing.player_area`).

## Why
The user's: the grid of bare lanes read as an unnatural square pattern; the player's area stays free of anything tall.

## Consequences
- The near grass and the rooms' low dressing grow across the invisible ways between open rooms; only taller pieces keep off.
- Judged by `tests/active_area_smoke.gd` (nothing over 0.3 on the area or a way, nothing at a walled room's door, low pieces on
  the area and ways thinned).

## Sources
FIX.1119.
