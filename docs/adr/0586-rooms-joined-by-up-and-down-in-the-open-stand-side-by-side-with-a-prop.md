# 0586 — Rooms joined by up and down in the open stand side by side with a proper stair
Status: accepted
Date: 2026-12-28   Decided by: the user
Tags: layout, heights, ways   Tickets: FIX.2227

## Evidence
2026-12-28, on an engine picture of room 1838 hanging as a deck over room 1834, the Great Square of Tirion:
"In such a case, when there is space east or south or may be in a half of this room, it might be better to place up and down rooms next to
each other and connect by a proper stair. This room hangig above the lower does not make sense if it is not a building storeys, if it is not
some tree platform or otherwise well explainable and easy to draw situation."

## Context
The layout draws an up/down pair of open rooms straight over one another, also where the words describe a dais or a terrace beside the
lower room and the cell next to it is free.

## Decision
Two rooms joined by up and down under the open sky stand side by side, in a free cell or half cell, joined by a proper stair (or the path or
slope the words tell). Every exit keeps its direction in the game, and no neighbour's way crosses another room.

They stay one over the other when that explains itself and is easy to draw: storeys of a building, a tree platform, and the like (a tower or
wall top, a rock or cliff ledge over a cave).

## Why
A room hanging over another with nothing to hold it does not make sense.

## Consequences
- Narrows [0203](0203-outdoor-up-down-rooms-that-are-truly-stacked-may-sit-on-a-storey.md): an outdoor room sits on a storey only when the
  stacking explains itself. [0018](0018-no-storeys-for-outdoor-heights.md) stands: the height of the raised room is a hand `elevation`.
- The first case is 1834 and 1838 (FIX.2227). The other places are listed for review. No layout rule is changed by this record.

## Sources
FIX.2227; `tools/place_by_hand/tirion_dais.json`; the engine picture of 1838 the user looked at.
