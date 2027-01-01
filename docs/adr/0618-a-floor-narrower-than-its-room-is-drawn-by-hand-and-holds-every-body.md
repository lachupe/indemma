# 0618 — A floor narrower than its room is drawn by hand and holds every body
Status: accepted
Date: 2027-01-01   Decided by: the user (the rule); High Worker with Moria (its form)
Tags: bake, caves, movement   Tickets: FEAT.924

## Evidence
The user, 2027-01-01: "Narrowing the floor doesn't automatically narrow where players can stand. We need to fix this. This has to happen sort of
automatically or manually".

## Context
Outdoors the bake measures where people can stand (people_floors.json). Inside, and where a model or a pit takes part of a room's floor, nothing
told the game, and figures stood over the drop.

## Decision
1. Where the ground cannot be measured, the hand draws the outline: a row of `open_floors` in `data/overlays/play_zones_hand.json`. The outline is the
   line a body's centre may reach, drawn for the largest body the game stands there. It says nothing about scale or dressing; a play zone
   (ADR 0479) does that, and no room has both.
2. The player, companions, mobs and Shift steps are all held to it, as they are to a measured floor.
3. The bake checks each row where the room is drawn, in map units, and stops with the row, the room and the reason where the game would pass
   the floor over or where it does not meet the open floor beside it. Rooms that lie apart are not compared: there the game walks from door
   to door.
4. A key of this hand file that nothing reads stops the bake, in an open floor and in a play zone.

## Why
A floor that looks narrow must be narrow for everyone. A row that is read only in part would say so nowhere.

## Consequences
- No room has such a row yet. Without one no file of the bake changes.
- Deriving the outline from the model itself stays open.

## Sources
FEAT.924; `bake/open_floors.py`, `docs/contracts/bake-rules.md` 6.4 and 6.5.
