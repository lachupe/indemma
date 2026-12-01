# 0136 — A room named as a cave is cave rock, whatever built kit it wears
Status: accepted
Date: 2026-11-26   Decided by: the user (via the coordinator)
Tags: caves, walls, bake   Tickets: FIX.656, FIX.655, FEAT.212

## The user's words
> Name wins: rock

(The user, 2026-11-26, on 116341 A Secret Cave, a CAVERN drawn with the Mannish kit of its culture, answering the coordinator's question; recorded in FIX.656.)

## Context
The cave shell (FEAT.212) left rooms whose name or terrain says cave (A Secret Cave, Moria's great caverns) as built
kit when the place around them was built, so caves showed people's walls. The Smugglers' Burrow's Landing (110036, a
CAVERN with Mannish walls and an underground lake) stood as an open box inside the cave (FIX.655).

## Decision
A room whose name or terrain says cave (cave, cavern, grotto, tunnel by nature) belongs to the cave shell's rock, even
when a built place's wall kit would otherwise reach it. A cavern that holds the cave's water (an underground lake,
pool, pond or mere in its words) is part of the cave whatever kit it has; worked walls in its words give the rock a
rough finish, not built walls. Built rooms that are not caves by name stay built, and the shell never cuts through
them (FIX.654).

## Why
The room's own name is the strongest word on what it is; a place's kit spreading into it is a default, not evidence.

## Consequences
bake/cave_shell/rooms.py owner_of() decides by this rule; tests in tests/test_cave_shell.py. Refines the cave shell
rules of FEAT.212. Moria's dwarven halls with streams keep their built walls (not caves by name).

## Sources
FIX.654, FIX.655, FIX.656; package s1126a (2026-11-26); bake/cave_shell/rooms.py.
