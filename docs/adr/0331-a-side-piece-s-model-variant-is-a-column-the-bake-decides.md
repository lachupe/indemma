# 0328 — A side piece's model variant is a column the bake decides; the game only draws it
Status: accepted
Date: 2026-12-11   Decided by: the user
Tags: sides, bake, props, variety   Tickets: FIX.963   Refines: 0133

## The user's words
Chose "Variant column in the bake" (2026-12-11, trackc-decide-1211) over new mesh names per family and over parking; no further words recorded.

## Context
Every side mesh draws one to three models, picked in the game by a hash of the edge (`SideDraw.variant_from`), with no room words, culture, state or hand
(fence 9,726 pieces: 75% split-rail, 25% wattle everywhere). ADR 0133 says variety is chosen by fit, the room's words, a hash of the room, a hand choice
winning; side meshes did none of it, and a model for a mesh sat in eight lists.

## Decision
- The bake decides each side piece's variant (from the course's kind, the room's culture, the desolation state, and a hand line which wins) and writes
  it as a column of `side_pieces.bin`. The game only draws the named variant; it never picks one.
- The mesh families live in one table that the bake and the game both read; adding a model touches that table only, and a contract test forbids
  the old lists.
- Fence is the first family; the others follow by the same column.

## Why
Not recorded beyond the choice; it follows ADR 0133 and AGENTS principle 1 (one writer, the bake, instead of a second chooser in the game).

## Consequences
FIX.963 is open with this carrier decided. Needs a bake, so a coordinator package, not a worker bake. Mesh-name variants (FEAT.318's way) are not used for this.

## Sources
FIX.963; ADR 0133.
