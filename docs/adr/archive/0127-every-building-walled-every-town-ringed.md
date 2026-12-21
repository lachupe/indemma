# 0127 — Every building has its own walls; every town, village and camp has one outer ring
Status: superseded by 0505
Date: 2026-11-15   Decided by: the user
Tags: walls, cities, sides, miniatures   Tickets: FIX.532

## The user's words
> It is in general always a ring, except for exceptions: piers, harbours, ferries, places where descriptions literally state that there is some opening and exit out.

## Context
FIX.532: town sides were drawn as nothing and kit walls were cut for other rooms' ways; per-room wall fixes kept leaving gaps
and stray cuts.

## Decision
- Two layers. Every building has its own walls. The city wall is an extra layer: one ring around the whole place, higher and
  different in look, not on every room.
- Every town, village and camp gets a ring even when its words name no wall; the words choose only its kind (stone, palisade,
  ruin).
- The ring is left out only at piers, harbours, ferries and places whose words state an opening out.
- Seen from outside, a miniature's outer walls define its exits to the outside (the gates and openings where its ways leave).

## Why
The user wants one model of which walls exist.

## Consequences
Refines [0036](0036-city-draws-its-own-walls.md). A special room still owns its sides inside the ring
([0105](0105-special-room-owns-all-its-sides.md)); city rooms stay in the city ([0109](0109-every-city-room-drawn-inside-the-city.md)).

## Sources
The coordinator's notes, 2026-11-15; FIX.532.
