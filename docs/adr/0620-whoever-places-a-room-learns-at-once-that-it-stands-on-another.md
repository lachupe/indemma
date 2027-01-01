# 0620 — Whoever places a room learns at once that it stands on another
Status: accepted
Date: 2027-01-01   Decided by: the user
Tags: map-edits, overlays, hand, testing   Tickets: FIX.2523

## Evidence
> This is a bit late, isn't it? Whoever moves the rooms, must use the tool. Whoever places the room, must find out and know that there is a conflict. The origin should find out earlier and fix it. Not the tool. (2027-01-01)

On the check that comes later:

> We can add it and count times it hits and each time find out how this happened (2027-01-01)

## Context
Two rooms in one place, or a hand's place lost because its base moved, came out in the package's gate. `place_by_hand.py apply`
refused it for the rooms of its own spec only, not for another spec's room whose base it moved. geo, the house tools, a merge of
two branches and a line written straight into the layer were not asked at all.

## Decision
One question, `tools/hand_conflicts.py`: does this change stand a room on another, or lose a place a hand gave, anywhere on the map?
Every tool that writes, joins or hands over places asks it before it is done and refuses, naming both rooms, their cells and the spec
or line that placed each. Whoever made the change mends it, in the change. A tool never mends it by itself. Places go into the hand layer
through the tools only. The late checks stay as a net: each hit is listed with its rooms, the spec and the commit that wrote each line, and
counted (the user's words, second quote). The worker's addition, not the user's words: each hit gets a ticket that closes the way it came in by,
and the count should stay 0. A hit is counted only on main or on a package's branch, once for the same kind and rooms.

## Why
The one who places a room knows what it is for. Found later, the same conflict costs a package's gate, a repair by somebody else and
sometimes a bake.

## Consequences
- An apply, a move, a merge of the hand layer and the text check of a branch that changed an overlay layer or the map take about half a minute for it, without Godot.
- The rule is stated in Python and in the game's own code (`OpsClashes`, `OpsWhere`); `tests/hand_conflict_cases.json` holds both to one answer.
- Where a layer states a sky, an environment, a building or a region that found.json does not hold yet, the map cannot be laid out without Godot: an apply
  then asks for its own rooms by the game's layout and says so, and the package asks again once found.json is fresh.
- What only a bake shows stays late: a thing by hand on ground that a removed building had held flat. The tools name those things as a warning.

## Sources
FIX.2523, FIX.2519, FIX.1137; docs/manual/map-edits.md "One room, one place".
