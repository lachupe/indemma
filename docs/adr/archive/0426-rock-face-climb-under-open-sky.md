# 0426 — Rock face climb under open sky
Status: superseded by 0506
Date: 2026-12-17   Decided by: the user
Tags: ways, layout, bake   Tickets: FIX.1000

## Evidence
Asked on 2026-12-17 how a climb up with nothing overhead should be drawn (room 10037's words describe a massive rock with a steep face, but
its way up was drawn as a rock column with a timber slab and a rope frame floating in open air, and the record read "hole" from "small holes
burrowed in the ground"), the user chose:

> Rock face climb (Recommended)

The option as asked: "Every climb up with nothing overhead draws as a rock face with a way up, never a rope or frame in the air; and "in the
ground" counts as a word for a way down, not a hole up."

## Context
ADR 0408 keeps a climbed way's kind when the room has no support and lets it stand free at its spot. A climb or a hole up into a room with
nothing drawn above (10037 up to the top of a rock) was drawn as a rope with slabs, and the space's shaft rim as a timber landing with rails,
hanging from nothing. The word reading took "hole" from any sentence naming a hole, including holes in the ground.

## Decision
- "Nothing overhead" is read from what the way leads into, not from the sky alone (`WayMouth.open_air`): both the room and the far room are
  under the open sky, and the far room carries none of the marks of something drawn above (data/props/way_shapes.json `overhead_marks`:
  aloft, a bridge, built, indoor, a watch platform, a wall top, a tree, a house, a deck).
- A climb or a hole up (`open_air_faced`) with nothing overhead and no model of its own is drawn as a rock face with a way up: the face
  carries its hand-holds, in the room and on the shaft rim of a way that enters a local space alike. It never has a rope, frame, slab or
  railed landing in the air.
- A trapdoor, a rope and a rope ladder up always have something overhead (a hatch in a floor, a rope from a tree, a well head, a platform)
  and keep their own look. A ladder, a tree and a way with its own model keep theirs; under a roof every way keeps its own look.
- "in the ground" is a word for a way down. A kind marked `sided` in data/props/ways.json (the hole) is never read from a sentence that
  names only the other side: "small holes burrowed in the ground" no longer gives a way up a hole; a sentence naming no side still does.

## Why
The user's choice above.

## Consequences
Revises no ADR. ADR 0408 stands as it is: a climbed way keeps the kind its words name, and a rope ladder named in the words is drawn as a
rope ladder; this decision only sets how a free climb or hole up looks when nothing is drawn above it. The look is decided in
src/runtime/rooms/way_mouth.gd (`open_air`, `rock_faced`) and read by the way builder and the shaft rim, which draw the one rock face
(RoomWaysBuilder.Mesher.rock_face). The word rule lives in data/props/ways.json and is read by both way-kind readers
(tools/found_gd/ways/room_ways.gd and bake/ways/kinds.py). The word rule needs a bake (step 3l) to reach the baked ways; the look follows
the baked rooms at once.

## Sources
FIX.1000, ADR 0408, ADR 0228; <storage>/ticket-analysis-1216/fix-1000.md.
