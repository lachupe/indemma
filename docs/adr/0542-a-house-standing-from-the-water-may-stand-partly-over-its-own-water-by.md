# 0542 — A house standing from the water may stand partly over its own water, by a hand's line
Status: accepted
Date: 2026-12-23   Decided by: the coordinator, from the user's words of 2026-11-20 and 2026-12-23
Tags: houses, placement, water   Tickets: FIX.1368

## Evidence
The user, 2026-11-20, of the hythe at 21446: "should be more central in the room, like eastern side".
The user, 2026-12-23: "It must be smaller, right? it's a squeezed in room on the western side of the room".
The hythe's room text: its floor extends out over the surface of the water.

## Context
At its own size the elven boathouse, standing wholly beyond the side line, reaches into the lawn's walkable core, where
the body arriving from the west stands and where the ground under the house cannot be lowered.

## Decision
A hand's front portal may state `over_line`, the units the house stands over the line into the room it is entered from.
Only a house standing from the water by its words (`on_water`) takes it, by less than its depth; the bake refuses it
on any other. The row says the same with a negative `gap`. The dry ground the drawn floor covers is lowered to the water
room's floor, judged by the water sheet, not classes.bin texels; no walkable core or walk is touched, and another
house's door threshold stays held. A way's threshold under the house's own box is lowered with the ground: at 21446,
21725 west's is lowered 1.8, and that way ends 2 behind the house's back wall. Cover is kept off the whole box on both
sides of the line.

## Why
The house is on the water: partly over its own river it covers no standing spot, no arrival and no core.

## Consequences
Refines 0163, which still refuses the old `inside` seat and keeps every other house outside its doorway.

## Sources
FIX.1368; bake/planes/building_fronts.py from_water().
