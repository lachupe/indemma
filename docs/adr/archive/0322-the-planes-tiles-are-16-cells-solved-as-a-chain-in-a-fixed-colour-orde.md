# 0322 — The planes tiles are 16 cells, solved as a chain in a fixed colour order, the whole map's parts shared by the fork
Status: superseded by 0467
Date: 2026-12-11   Decided by: the user (via the coordinator)
Tags: bake, land, perf, store   Tickets: PERF.76, PERF.77, FEAT.517

## The user's words
2026-12-09, on the planes tiles:
> I thought we said we want to spit this into 8x8 room max or something

2026-12-11, on the worker's findings:
> What is chain and how do you think you can remove it? 16 probably is ok size

> THis still may be a deijskstra style spreading algorithm, not just serial on by one

> I didn't get why it has to be 9 colour order and not just one colour, but ok

Standing (ADR 0261):
> we expect the blast radius of changes to be rational and small

## Context
The planes stage solved 62 tiles of 35 cells in reading order. Each tile was solved on the land the tiles before it had left. This is the
chain: a tile reads the land, the water and the rooms within 10 cells of its own cells (`planes_faces.READ_CELLS` = MARGIN 3 + SUB_EXTRA 3
+ 4 spare), holds its window's edge at that land, and writes its cells eased into the land round them. ADR 0261's surface tiles are
pure functions of the stage's inputs. The planes tiles never followed their 8-cell size. In reading order, a re-solved tile moves the
land that every later neighbour reads, and so on to the end of the map. The keep marked every tile within 32 cells of a change dirty.
That margin was the tolerance keep's effect footprint (FEAT.163), not what a tile reads. Release stage 2 solved 59 of 62 tiles for 48 ledge
courses. Findings: PERF.76's ticket and `<storage>/bake-model/switch/speed/PERF76.md`.

## Decision
- The planes tiles are `planes_faces_stage.TILE_CELLS` = 16 cells. A tile reads within `planes_faces.READ_CELLS` of its cells. That one
  reach sets which tiles wait for which (`near()`: within 2 x READ_CELLS on both axes), the live land part a kept outcome is checked
  against, and the reach a changed room record or grid window wakes.
- The tiles stay a chain: each tile is solved on the land of the tiles near it that come before it. The order is a fixed colouring by
  place: a tile's colour is (row mod k, column mod k) on the block's grid (`colour_of()`). k is the least number for which no two tiles of
  one colour are near (`colours()`: 1 + ceil(2 x READ_CELLS / TILE_CELLS), 3 for 16 and 10, so 9 colours). `tiles_of()` orders the tiles
  by colour, then in reading order. The order is a function of the tiles' places alone, never of what changed. A warm bake gives the land
  a cold one gives.
- The tiles spread like that order allows, not in rounds. All tiles of a colour are free at once, and a tile starts as soon as its earlier
  neighbours are committed (`tiles_side_by_side()`). Commits of one colour never meet. CommitOrder still puts the lists and the reaches' ids
  in tile order.
- The ripple bound: a re-solved tile can move only tiles of later colours near it, and those only tiles of still later colours. A tile of
  the last colour moves none. A tile of the first colour moves at most the 107 tiles its later-colour chains reach. In reading order the
  ripple reached every later tile.
- A window's context leaves out the whole map's parts (`surface_bake.WHOLE_MAP`: the filled coarse land, the coarse water and the
  mountains' field). `surface_bake.whole_map_of()` makes them once of every room before the tiles fork. Each window's
  `build_constraints(whole=)` takes them, and the children inherit them. A window kept between processes is `window_state()`, put back by
  `install_window()`. The filled land is keyed per tile as a grid input (`whole.land`).

## Why
"16 probably is ok size". A tile's reach (10 cells) is larger than an 8-cell tile. Its window would hold 3.1 times its own area (16 cells:
1.9; 35 cells: 1.4). A change wakes every tile within its reach, so tiles smaller than the reach do not make the re-solved area smaller.
The chain stays, because a tile holds its window's edge at its neighbours' solved land. That is what keeps the seams between tiles
continuous, and pure tiles would change the land between the rooms more. The colours turn the chain's reach into a bound: one colour would
be reading order, where a ripple has no end. "deijskstra style spreading": the tiles run as soon as the land they read is final, not
one by one and not in waiting rounds. The whole map's parts were 133 MB of each window's 140 MB pickle. At about 250 tiles of 16 cells,
that is 35 GB written to the scratch disk.

## Consequences
- The land between the rooms moves slightly against 35-cell tiles in reading order (other windows, other order, the whole map's fill
  under every window). The rooms keep their floors, which are the room planes' global solve. This is a visible change: the coordinator's
  cold bake and the user's look are its proof.
- Refines ADR 0261 for the planes stage only. The land tiles stay 8 cells with 4 of overlap.
- The ledge courses are no input of the planes tiles. A notch reaches a tile as its land, the live part checked where the tile runs. The
  step log counts those tiles as "land moved".
- Open: a smaller reach (what a tile writes is MARGIN, what it reads is READ_CELLS) would need fewer colours and give a shorter ripple.

## Alternatives considered
Pure 8-cell tiles blended like the land tiles (no chain: a look change at every seam, and 3.1 times the window area). Reading order (an
endless ripple). Rounds with a wait between colours (the same land, less at once).

## Sources
PERF.76, PERF.77; `tools/planes_faces_stage.py` (TILE_CELLS, colours(), colour_of(), near(), tiles_of(), tiles_side_by_side()),
`bake/planes/planes_faces.py` READ_CELLS, `bake/planes/planes_keep.py`, `bake/surface/surface_bake.py` (WHOLE_MAP, whole_map_of(),
window_state(), install_window()); tests/test_planes_pieces.py; the coordinator's message, 2026-12-11.
