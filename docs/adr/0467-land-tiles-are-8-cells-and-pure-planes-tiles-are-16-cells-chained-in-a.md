# 0467 — Land tiles are 8 cells and pure; planes tiles are 16 cells, chained in a fixed colour order
Status: accepted
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-05 and 2026-12-11)
Tags: bake, land, surface, store, perf   Tickets: FEAT.517, PERF.76, PERF.77

Note: Accepted (merges two accepted decisions; no new rule).

## Evidence
- 2026-12-05: "I'd prefer smaller tiles and limited reach solved in a different way. May be by applying ridges etc separately as an extra step,
  the long ones at least."; standing: "No straight lines in nature"; "we expect the blast radius of changes to be rational and
  small" (0261)
- 2026-12-11: "16 probably is ok size"; "THis still may be a deijskstra style spreading algorithm, not just serial on by one" (0322)

## Decision
**Land tiles** (from 0261)
1. Tiles are 8 cells with 4 of overlap (`surface_recipe.py` TILE_CELLS, OVERLAP_CELLS; readers take them from `ctx.py` CORE / OVERLAP).
2. One owner of the blend, `surface_window.py tile_weight()`: smoothstep ramps read at coordinates moved by a noise of up to BLEND_WANDER
    (6) points, by global point index (one noise for the whole map, never by window), half width OVERLAP less the wander. The weights sum
    to 1; no blend line is straight. No brick or rotated layout.
3. The solve stops by its tolerance (CG_TOL 1e-6). CG_ITERATIONS (3000) is a cap no sound tile meets; one that does is named in a WARN
    line. A tile is a pure function of its inputs' bytes: no warm start, no stored previous
   solution.
4. The blended land leaves on the 1/1024 grid as `land_block` pieces of 8 x 8 cells (int32 steps), written only by `surface_bake.py`
   (`blend_blocks()`; `put_land_blocks()` in 0261), put only when
    their bytes change. The readers after the tiles wake on the blocks whose land moved by a grid step. A block whose tiles' input hashes are
    unchanged is read back.
5. Every object the surface is built from is a piece keyed by its identity, never its place in a list: a plate and its side cuts by the
    room id, a corridor by its exit pair, a lip line by "ridge/room" (`constraint_pieces.py`), each stamped with the hash of what
    its builder reads within a stated reach (a recorded-read test fails a read outside it). A tie-break between two rooms' plates is the room id.
6. Land under a room's old block is filled hole by hole from the land round it (`fill_coarse()`): "Fill under a room is the correct thing
    to take."
7. The long land (base land, the mountains' field, explicit ridges and courses with their own ids) is its own step, not a wider tile.

**Planes tiles** (from 0322)
8. Planes tiles are 16 cells (`planes_faces_stage.TILE_CELLS`) and read within `planes_faces.READ_CELLS` (MARGIN 3 + SUB_EXTRA 3 + 4 =
    10). That one reach decides which tiles wait (`near()`: within 2 x READ_CELLS on both axes), the live land part a kept outcome is
    checked against, and what a changed room record or grid window wakes.
9. They are a chain: each is solved on the land of the near tiles before it. The order is a fixed colouring by place, (row mod k, column mod
    k) with k = 1 + ceil(2 x READ_CELLS / TILE_CELLS) = 3, so 9 colours; by colour, then reading order; never by what changed. A warm
    bake gives the land a cold one gives.
10. A tile starts as soon as its earlier neighbours are committed (`tiles_side_by_side()`), not in rounds. CommitOrder keeps the lists and
    the reaches' ids in tile order. A re-solved tile moves only near tiles of later colours.
11. The whole map's parts (`surface_bake.WHOLE_MAP`: the filled coarse land, the coarse water, the mountains' field) are made once before the
    fork (`whole_map_of()`) and inherited, never in a window's context. A window kept between processes is
    `window_state()`, put back by `install_window()`. The filled land is keyed per tile (`whole.land`).
12. Ledge courses are no input of the planes tiles; a notch reaches a tile as its land.

## Why
Smaller windows and identity keys keep the work near the edit. The planes tiles' reach (10 cells) is larger than 8 cells, so smaller ones would not
shrink the re-solved area; the chain keeps their seams continuous, and the colours put an end to its ripple.

## Consequences
- The land is put on the grid of ADR 0466 by the same `on_grid()`.
- The step log counts a planes tile reached by a notch as "land moved".
- A removal inside a large hole refills that hole; accepted. (from 0261)
- Open: mountain blocks per change, and the other context steps before the objects; a smaller planes reach (fewer colours, a shorter ripple).
- Turned down: 4-cell tiles, a brick layout, a looser stop, pure 8-cell planes tiles, reading order, rounds with a wait between colours. A long ridge
  as one crest line is a look change for the user to ask for.

## Replaces
- 0261: carried in 1-7. Dropped: the version change, the tile counts and the measurements.
- 0322: carried in 8-12. Dropped: the 35-cell history and the measured sizes.

## Sources
ADRs 0261, 0322; `bake/surface/surface_window.py`, `surface_bake.py`, `constraint_pieces.py`; `bake/shared/surface_recipe.py`, `ctx.py`;
`bake/planes/planes_faces_stage.py`, `planes_faces.py`, `planes_keep.py`; `tests/test_surface_blend.py`, `tests/test_planes_pieces.py`.
