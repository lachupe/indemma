# 0415 — Side tiles become baked chunks: a Python step decides model-free rows per tile, the game fills ready buffers
Status: proposed
Date: 2026-12-17   Decided by: the FEAT.655 worker, in the absence of a Bake reshaping owner on the board (the coordinator's view of 2026-12-17: a separate step with its own stamps, checked against ADR 0140 and ADR 0328)
Tags: bake, perf, walls   Tickets: FEAT.655, PERF.36, FEAT.586

## Evidence
The user, 2026-12-17: "Implement it in the simpliest way, but without breaking any bake rules - per-edit should be possible
and cheap! change detection, no unnecessary fan out etc". Earlier the same day: "Refine loading this ready tiles on demand.
I.e. keep them in memory, but swap in for rendering in advance". Design and probe: FEAT.655's links.

## Context
The probe (poc/world-chunks-1217) flattened tiles the game had built. A bake cannot do that: the bake may not reference
`src/runtime/` (architecture rule `split_edge`, enforced), ADR 0328 moves the bake to Python, and `SideDraw.pose_tile()` reads
model facts from loaded meshes (fit, foot, palette check, tree heights per kit) through about twenty runtime classes. The
side pieces' dial value depends on those facts (`SideDial.custom_of()` reads the posed height), so no complete instance
buffer exists without the models.

## Decision
- A new Python step (tag `8c`, folder `bake/side_chunks/`) owns kinds `side_chunk.in` (a tile's stamp: the sha of everything it
  read) and `side_chunk.rows` (the tile's rows). A tile is a 64-unit square of one frame and storey, the side tiles' key.
- Per tile it decides everything that does not need a model: each record's place, turn, width, height, colour, edge, the
  model variant key and closing flag, the tree kind per tree kit, the land height under it, the side's across direction and
  the distance to the nearest opening; the bank arrays per edge; the kit pose groups per edge. Every closed record is
  included; nothing depends on the player's knowledge.
- A tile is computed again only when its stamp moved: its own and its eight neighbours' records, its kit rows, its edges'
  verdicts, the land it samples and the dial table. No whole-map pass and no fan-out past the 3 x 3 neighbourhood.
- An exporter step (`8ce`) writes `side_chunks.bin`: a header, an index of (frame, storey, x, y) to offset and length, and one
  compressed blob a tile; written only when the pieces' digest moved.
- The game reads every tile into RAM on worker threads during Loading, nearest the login room first, and there turns rows
  into ready MultiMesh buffers with the models' facts (the only work left that needs a model). A ring round and ahead of
  the player is handed to the renderer, charged by bytes and time a frame, released behind with a margin.
- The player's knowledge (a room seen, the body's lifted storey) is a per-row edge mask on the ready buffers. A secret find
  changes no tile. `SideDraw`'s posing, model-fact learning and tile jobs are deleted; no second path stays.

## Why
Model-free rows keep the bake in Python and inside the architecture split; the stamp per tile keeps a one-room edit to the
tiles it reaches; the per-row work left in the game is arithmetic on rows already in RAM, done off the main thread.

## Consequences
Refines the side-tile step of the whole-world design (FEAT.655). Room tiles (8t ground, trees, props) keep their own
producer. Status stays proposed until the Bake reshaping owner or the user confirms it.

## Sources
FEAT.655; `src/runtime/world/side_draw.gd`; `tests/architecture_smoke.gd` (`SPLIT_SIDES`); ADR 0328; ADR 0140.
