# 0261 — Land tiles are 8 cells with 4 of overlap, blended by smooth wandering weights; the land leaves them as blocks on the 1/1024 grid
Status: superseded by 0467
Date: 2026-12-05   Decided by: the user (2026-12-05)
Tags: bake, land, surface, store   Tickets: FEAT.517

## The user's words
On the tiles' downsides (seams on a straight grid, limited reach, grid placement, uneven finish):
> I'd prefer smaller tiles and limited reach solved in a different way. May be by applying ridges etc separately as an extra step, the long ones at least.

Standing:
> No straight lines in nature

> we expect the blast radius of changes to be rational and small

> same holding given threshold and deviations margin

## Context
The release surface solved the land between the rooms in tiles of 16 cells with 5 of overlap, blended by linear weights on the tile grid,
each tile stopped after 700 iterations. A tile solves only a residual over the base land, which already carries the long features
(ridges, valleys, the mountains' field, the hand's summits and courses), so the tile never carried the long land: "limited reach" was
already solved by that separate step. The seam was real but small, and came from the linear blend's kink on straight lines, not from the
tile size (Fable's measurements, the knowledge base's bake-model study FABLE-TILES; the proof of this change: PC-TILES).

## Decision
- Tiles are 8 cells with 4 cells of overlap (a 16-cell window): `bake/surface_recipe.py` TILE_CELLS, OVERLAP_CELLS; every reader takes
  them through `bake/ctx.py` CORE / OVERLAP.
- One owner of the blend, `bake/surface_window.py tile_weight()`: smoothstep ramps across each overlap, read at coordinates moved by a
  noise of up to BLEND_WANDER (6) points by global point index (one noise for the whole map, never by window), half width OVERLAP less the
  wander. The weights sum to 1 at every point; no blend line is straight. No brick or rotated layout.
- The solve stops by its tolerance (CG_TOL 1e-6); CG_ITERATIONS (3000) is a cap no sound tile meets, and a tile that meets it is named
  in a WARN line. A tile stays a pure function of its inputs' bytes: no warm start, no stored previous solution.
- The blended land is put on the 1/1024 grid and leaves the tiles as `land_block` pieces of 8 x 8 cells (int32 steps), written only by
  `bake/surface_bake.py put_land_blocks()` and put only when their bytes change: the readers after the tiles wake on the blocks whose
  land moved by a step of the grid. The grid is the heights' own (ADR 0260): `bake/solver.py on_grid()` rounds the land too.
- Every object the surface is built from is a piece keyed by its identity, never by its place in a list: a room's plate and its side
  cuts by the room id, a corridor by its exit pair, a lip line by "ridge/room" (bake/constraint_pieces.py), each stamped with the hash of
  what its builder reads within a stated reach (a recorded-read test fails a read outside it). A plate's tie-break between two rooms is
  the room id, not its place in the specs list (a removal renumbered every later plate and re-solved nearly every tile).
- The land under the rooms' old blocks is filled hole by hole from the land round each hole (surface_bake.fill_coarse()); the user,
  2026-12-05, on the choice between that, a fill from the bare heightmap and a local-radius fill: "Fill under a room is the correct thing
  to take". A removal inside a large hole refills that hole (measured: about 40 cells); that is accepted.
- The land blocks are blended block by block from the tiles over them; a block whose tiles' inputs hashes are unchanged is read back.
- The long land stays a step of its own (the base land, the mountains' field, the explicit ridges and courses with their own ids), not a
  wider tile. Making it per change (mountain blocks) is the next brief.

## Why
Smaller tiles cut the blast radius of an edit (a one-room edit stops at a 16-cell window instead of 26) at no measurable cost in the
land's shape against one piece; the smooth wandering blend takes away the straight crease ("No straight lines in nature"); the grid and the
blocks make "no change" exact ("same holding given threshold and deviations margin").

## Consequences
- Every tile piece's bytes change once (VERSION surface-6); the land between the rooms moves by up to a few tenths of a unit in a few
  places (pictures for the user's look before landing). Plates and corridors do not move.
- About three times as many tiles; each smaller. Seconds and the proof: PC-TILES in the bake-model study.
- Open: mountain blocks; the other context steps before the objects per change.

## Alternatives considered
Tiles of 4 cells (9 times their core in overlap, measured worse); a brick layout (keeps the straight row lines, gains nothing measured);
a looser stop (visibly worse); a long ridge as one crest line through its rooms (a look change, for the user to ask for).

## Sources
FEAT.517; `bake/surface_window.py`, `bake/surface_bake.py`, `bake/surface_recipe.py`; tests/test_surface_blend.py; the coordinator's
notes and Fable's study of the tiles, 2026-12-05.
