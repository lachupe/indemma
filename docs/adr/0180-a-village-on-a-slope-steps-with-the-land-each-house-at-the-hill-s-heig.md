# 0180 — A village on a slope steps with the land: each house at the hill's height under it
Status: accepted
Date: 2026-11-30   Decided by: the user
Tags: miniatures, layout, land, bake, heights   Tickets: FIX.308, FIX.703

## The user's words
> Step a village on a slope

(the user's choice, 2026-11-30, between "step a village on a slope", "Bree only, whole villages higher" and "step only where I
say", asked about Bree's villages at the foot of Bree-hill; before it: "Is the city actually cl8mbing the hill?" and "Ok, keep
working, fix both things for bree".)

## Context
A miniature was drawn as one flat terrace at one level, the median of its rooms' floors (the coordinator's decision of
2026-10-18, the user: "Miniatures are bigger problems. We draw them flat"; FIX.330 then joined a miniature's groups into one).
Bree's villages are one cell each: Staddle stood at 5.6 and the Fields of Combe at 5.1 at the hill's foot, the pipe-weed fields
at 9.7 partway up and the crest at 12. In the pictures of FIX.308 round 8 the hill rose behind level shelves of houses, and
the town did not read as climbing it.

## Decision
- A miniature of two rooms or more in the open (no room dug or under water: TUNNEL, CAVERN, UNDERWATER) whose surrounding land
  (the land's rooms within a cell of its rooms) spreads more than 1.5 m steps: each room stands at the land's height under it
  (the floors round it, the nearer the more), within that spread, two touching rooms at most 1.2 m apart.
- The village as a whole stays at its own level: the steps are centred on it; only its houses spread up and down the slope.
- A spread under 0.5 m is level land, over 6 m a cliff or mountain beside it: one level, as before. A room the hand states
  (heights_hand) keeps its stated floor.
- Each room's plate is flat at its own level; the plates of rooms on one level join over the side they share.
- One rule in the bake: `bake/surface_plates.py` terrace_steps(); `bake/miniature_levels.py` keeps the steps in the floors and
  stands it writes (heights.json), which the client reads per room.

## Why
The user wants Bree's houses to climb its hill (FIX.308 option A, "the rooms climb with the hill"); a flat shelf per village
kept them level at its foot.

## Consequences
- Refines the 2026-10-18 "we draw them flat" rule and FIX.330's one terrace per miniature: flat stays for level land, single
  rooms and dug places.
- Other open-air miniatures on a slope step too (on the 2026-11-29 bake, about a dozen besides Bree's three).
- The Field of Pipe-weed's hand statements at 9.7 (HS.77-91) go: they held its rooms level.
- The square turf aprons under Bree's miniature houses (FIX.703) go in the same branch: a turf apron is a hobbit hole's only.

## Sources
FIX.308 (rounds 3 and 8), FIX.703, FIX.330; `bake/surface_plates.py`, `bake/miniature_levels.py`, `tools/room_planes.py`,
`src/runtime/rooms/map_roof.gd`; tests/test_miniature_terraces.py, tests/test_miniature_levels.py, tests/smial_roofs_smoke.gd.
