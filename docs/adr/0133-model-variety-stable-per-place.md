# 0133 — Model variety is stable per place: chosen by fit, room words and a hash of the room, never at random
Status: accepted
Date: 2026-10-07   Decided by: the user
Tags: models, props, placement

## The user's words
> I would like to have variety, but somehow the same variety ... next time when game is restarted, the same stair should be there, unless we edit the map

And that the choice may depend on size: "Higher, smaller etc".

## Context
Meshy stairs were being imported, several models for one kind of thing.

## Decision
When several models can draw the same thing (stairs, props, entrances), pick per place with nothing that changes between runs:
1. filter by fit (size, proportions);
2. prefer models whose tags the room's words name (mossy, broken ...), else the plain ones;
3. choose among the rest by a hash of the room id (and direction or slot);
4. a hand choice in the overlay wins.

## Why
The world should feel varied but stay recognisable; a place must not change its look between sessions.

## Consequences
The stairs do this in `RoomWaysBuilder.chosen_model()` (src/runtime/rooms/room_ways_builder.gd); reuse that pattern.

## Sources
The coordinator's notes, 2026-10-07.
