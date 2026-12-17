# 0190 — One hall has one floor and one ceiling; a painted ceiling is a smooth vault between stone ribs
Status: accepted
Date: 2026-11-30   Decided by: the user
Tags: rooms, floors, ceilings, dwarven   Tickets: FEAT.285, FEAT.420

## The user's words
> "floor around the towers, in their room is not the same as in other parts of the hall"

> "the mountains are not visible - there is this low ceiling ... I am pretty sure, it has to be one and the same floor and one and the same ceiling. High one."

> "They are just lost here ... If they are there, that should be an ansamble."

> "in one room there is the ceiling, in the other the trees. We need to figure out where is what, what is everywhere, but mentioned once."

> "Btw, is it me ot the tiles do not stack with the current ceiling geometry? Both here and in case of clouds ceiling?" and then: "Take inspiration in images we generated"

## Context
The landed Blue Mountains halls (package s1130i) were judged in pictures on 2026-11-30. In the great cavern Gabil Felak the
three mountain towers' cells drew a paved floor and a low ceiling of their own (black blocks over the mountains). Trader's
Way, one hall, drew two kinds of vault at two heights. Its painted sky and Kizdin Crafts' carved tracery were laid over
every block, joint, rib and skirt of the vault by a triplanar projection in each room's turned frame: smeared on the slopes,
turned room by room, the sky running down the walls. Lone stalagmites stood in Felak Mahal, whose words carve them into
statues of Mahal. The look study L2 (Trader's Way, FEAT.420) shows the sky on one smooth vault between broad stone arches.

## Decision
- A hall (rooms its readings or hands name as one `ceiling_hall`, and the open rooms joined to it) has one floor and one
  ceiling, around what stands in it too: its rooms take the hall's ceiling kind (the one most of them have, among vaults or
  among rock) and its size, so it stands at one height. A place standing in a hall (a carved mountain) takes the hall's
  floor and ceiling where it is seen from outside; the rooms inside it keep their own.
- A ceiling that carries a picture (data/props/murals.json `ceilings`) is a smooth vault: the picture on its panels alone,
  laid from below in the world's frame so it runs on from room to room; its ribs (broad, at the room's ends and middle),
  ends and skirts are the walls' stone. A ceiling picture tiles: its opposite edges are checked before it is installed.
- Natural formations stand as an ensemble in a room that reads as a cave, or not at all, never one lost piece; the whole
  sentence is read (Felak Mahal's stalagmites are "carved masterfully into statues").
- For a hall or a street, list what its words say and what holds for the whole place though one room says it; that is
  applied to every room of the place, and one-room things (a park, a statue, a well) stay in their room. The list is shown
  to the user before editing.

## Why
The user's judgement of the pictures: a hall reads as one place only with one floor and one ceiling, and a painted ceiling
only reads as painted when the picture lies cleanly on a vault, as in the look studies.

## Consequences
Refines ADR 0186 (ceilings by hall kind) with the form of a painted ceiling. Code: RoomCeiling.hall_kind(), the `painted`
plan and build_vault()'s smooth panels, src/runtime/world/shaders/ceiling_art.gdshader. Data: the three mountain cells of
Gabil Felak in hall h60 (data/overlays/readings.json). The cavern's dark still shows per-room sheet edges; a place-wide
envelope (FEAT.29) is the open step. Felak Mahal's carved figures wait for a model choice.

## Sources
FEAT.285; the Blue Mountains state notes in storage (bm-halls, HANDOVER-2026-11-30); look study L2 in
docs/image-batches/2026-11-30-bm-halls-2 (the paste copy) and mume3d-knowledge generations/image-batches/2026-11-30-bm-halls-2-chatgpt.md.
