# 0415 — Side tiles become baked chunks: a Python step decides model-free rows per tile, the game fills ready buffers
Status: accepted
Date: 2026-12-17   Decided by: the Performance session (FEAT.655); no Bake reshaping session exists on the board, and the coordinator's view of 2026-12-17 was the same (a separate step with its own stamps, checked against ADR 0140 and ADR 0328). Accepted 2026-12-17 as the Performance session's call.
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
- Step 7s puts each side tile's pieces in the store (`bake/side_pieces/tile_pieces.py`, kind `side_tile:rec`, read-on-write):
  the tile's records with meshes, roles and edges named in the piece (each edge with its flags), its kit batches, and on the
  world's storey 0 the fine land and cuts under the tile with a margin. A tile is a 64-unit square of one frame and storey.
- A new Python step (tag `8c`, folder `bake/side_chunks/`) reads only those pieces (ADR 0328: no file another step writes, no
  input-file sums) and owns kinds `side_chunk.in` (a tile's stamp: the digest of its own piece and of what it reads of its
  neighbours') and `side_chunk.rows` (the tile's rows, zstd). Its freshness is the store's: the changed-pieces queue past its
  cursor, and its code key is the code it ran (bake/shared/code_ran.py), so every module it reaches moves it.
- Per tile it decides everything that does not need a model: each closed record's place, turn, width, height, colour, edge (by its
  key), closing flag, the variant pick (a spot's hash; a linear piece's pick stays the game's, it hashes the game's edge number), the
  tree's classic kind and trial seed, the land height under it (world storey 0), the distance to the nearest opening, each edge's
  across direction; the bank arrays per edge (BankMesh.arrays_of() of that edge's pieces, so a knowledge mask hides a whole edge's
  bank); the kit pose groups per edge with each row's role, and the kit lines. Every record of an edge the bake closed is included;
  nothing depends on the player's knowledge, the game's exclusions (`SidePieces.of()`), cave shells or the distance dial (the dial's
  value needs the posed height, so the game computes it).
- A tile is computed again only when its stamp moved: its own piece (records with names, so renumbered tables wake nothing,
  kit batch and land) and its neighbours' openings and bank pieces that reach it (the same reach the banks read). Only the
  moved pieces' 3 x 3 neighbourhoods are read and stamped; when no piece moved and the code is the same the step stops at once.
  No whole-map pass but on a code change; finished tiles are committed in batches, so a stopped run resumes with the rest.
- An exporter step (`8ce`) writes `side_chunks.bin`: a header, an index of (frame, storey, x, y) to offset and length, and one
  compressed blob a tile; written only when a tile's rows changed since its last write.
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
producer. Proof (2026-12-17, a scratch copy of the piece store): the Python rows equal SideDraw's bit for bit on the 117089 and
6321 windows (rows, banks, kit groups and lines). Review fix (2026-12-17, FEAT.655 F1): 8c moved from side_pieces.bin and
file sums to 7s's tile pieces; on a scratch store the whole map from pieces is bit-equal to the earlier file, an unchanged replay
stops in 5 ms, a one-room edit computes 1-2 tiles in under 0.1 s.

## Sources
FEAT.655; `src/runtime/world/side_draw.gd`; `tests/architecture_smoke.gd` (`SPLIT_SIDES`); ADR 0328; ADR 0140.
