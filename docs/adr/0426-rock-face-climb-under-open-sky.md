# 0426 — Rock face climb under open sky
Status: accepted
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
ADR 0408 keeps a climbed way's kind when the room has no support and lets it stand free at its spot. In a room under open sky that drew
ropes, rope ladders, trapdoors and holes up as a rope with slabs, and the space's shaft rim as a timber landing with rails, hanging from
nothing. The word reading took "hole" from any sentence naming a hole, including holes in the ground.

## Decision
- A way up whose room has nothing overhead (its sky is open) and whose kind is one of `open_air_faced` in data/props/way_shapes.json (rope,
  rope ladder, trapdoor, climb, hole) is drawn as a rock face with a way up. It never has a rope, frame, slab or railed landing in the air.
  A way with its own model, a ladder (ADR 0408) and a tree keep their own look; under a roof a way keeps its own look.
- "in the ground" is a word for a way down. A kind marked `sided` in data/props/ways.json (the hole) is never read from a sentence that
  names only the other side: "small holes burrowed in the ground" no longer gives a way up a hole; a sentence naming no side still does.

## Why
The user's choice above.

## Consequences
Revises ADR 0408's free-standing rule for rooms under open sky: the kind stays as the words name it, but its look there is the rock face.
The look is decided in src/runtime/rooms/way_mouth.gd (`rock_faced`) and read by the way builder and the shaft rim. The word rule lives in
data/props/ways.json and is read by both way-kind readers (tools/found_gd/ways/room_ways.gd and bake/ways/kinds.py). The word rule needs a
bake (step 3l) to reach the baked ways; the look follows the baked sky at once.

## Sources
FIX.1000, ADR 0408, ADR 0228; <storage>/ticket-analysis-1216/fix-1000.md.
