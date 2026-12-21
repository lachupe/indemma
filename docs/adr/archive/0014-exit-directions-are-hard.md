# 0014 — Exit directions are hard constraints in every layout
Status: superseded by 0500
Date: 2026-10-11, 2026-10-29   Decided by: the user
Tags: layout, exits, directions   Tickets: FEAT.140

## The user's words
> Exit directions are most critical. Sizes of the halls may affect some layouts for sure, but directions, visibility of the tunnels ... is important.

## Context
The Oct 11 "direction first" landing made an exit's declared direction the first check. On 2026-10-29 the round-2 Moria
preview treated directions as soft least-squares terms against hall blocks, and simple straight crosses broke.

## Decision
In any derived or generated layout the precedence is:
1. exit directions are hard: a compass exit may get longer, never sideways or diagonal; an up exit goes up, a down exit down
   (description-backed exceptions are explicit and inspectable);
2. sight lines along tunnels and corridors stay straight;
3. heights from the text;
4. hall sizes last: a hall grows only if its doors and corridors stay straight.

Structures first: loops, corridors, crosses, halls with doors and stair runs are rigid shapes placed first; only big
features (shafts, huge halls) bend whole corridors; no room falls out of its shape.

## Why
Directions and tunnel sight lines are what a player reads; hall size is secondary.

## Consequences
"Exits drawn as their direction" is reported after snapping to cells. Layered places follow [0045](0045-layered-places-follow-exits.md).

## Sources
The coordinator's notes, 2026-10-29; docs/decisions/current-project-decisions.md "Directions, miniatures and instances".
