# 0134 — An open-world building is a model on a level socket, never kit walls on the land
Status: accepted
Date: 2026-11-25   Decided by: the user via the coordinator
Tags: houses, walls, models   Tickets: FEAT.271

## The user's words
> In the outside world, I'd like not to use kit walls. For the houses we should use some models and proper socketing: if a house sits on a socket, the walls should not drift around and down the hill.

And of the temples and the crypt (2026-11-25, through the coordinator): they get models, not exceptions.

## Context
Step 1 of FEAT.271 drew 270 buildings "in place": the model over the room, its kit walls inside. A building drawn in place has no pad of its own:
MapRoof stands the model over its rooms on the land as the height solve left it, and 16 of 101 such rooms lay more than the walk limit off their
door's floor (up to 10.7 units). The 2026-11-24 trial that made them instances moved 2,046 floors; its cause was found and fixed (75c1931e5).

## Decision
- Every free-standing building of the open land is a place of its own (an instance, or `house_apart` where the rules already made its place) with
  its model outside on a level pad at its main way's floor (bake/building_fronts.py lay(): the footprint set to the floor, else a levelled strip
  inside the doorstep room, else said why). No kit wall stands for it on the land.
- Temples and ruined temples take Temple_Ancient_Stone (the stand-in until `building:temple-elven`), a small crypt the Dark Chapel at a hut's share,
  a tower the bake's tower front, a hollow tree or a hive its piece, a dugout an overgrown earthen hole.
- A building's cellar or loft (a room reached only up or down from it) is its room; a building whose every way leads into one place is that place's.
- Kept where they stand, each with its reason in tools/place_by_hand/house_waves.json: rooms of miniatures and of towns (a separate case, not now),
  rooms a hand placed or a hand line holds, buildings with no dry compass way or no floor at the doorstep, no seat within the fill limit, a room the
  layout stacks on the land. One on unlevel land says it waits for a pad. A place the hand rejected (Hobbiton) stays as it is.

## Why
Walls that follow the land drift down the hill; a model on a level socket does not.

## Consequences
Refines 0086 (open-world buildings get models, not kit walls). The in-place path still has no pad: what is kept there on unlevel land needs one
(or its own place) in a later step. Miniatures and instance cities are not covered. Exceptions stay only in house_exceptions.json.

## Sources
FEAT.271 (Plan 2026-11-25, step 3 notes); tools/house_waves.py; tools/house_spaces.py; tests/test_house_waves.py (Socket, Joining).
