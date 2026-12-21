# 0461 — The edge step is Python; edges are pieces of the store with one writer
Status: accepted
Date: 2026-12-21   Decided by: the user (2026-12-05 "Retire it"; 2026-12-07 "finish edges in Python"); the piece layout on delegated design
Tags: bake, architecture, store, edges   Tickets: FEAT.516, FEAT.517

Note: Accepted (merges two accepted decisions; no new rule).

## Evidence
- 2026-12-05, on the door re-bake: "Retire it"; "results do not have to know which inputs exactly caused them"; "Name should be ID and never
  searched or matched in any other waz but exact ID match"; "Transformers shall be allowed to read inputs they need and write
  outputs they deem as changed" (0257)
- 2026-12-07: "finish edges in Python" (0295)

## Decision
1. The edge step is `bake/edges/transform_edges.py` with `per_room.py`. It runs after the rooms layout step, reads the `layout_room` and
   `layout_space` pieces, decides again only the records an edit reaches, and writes `edges.json.gz`. (from 0295) It is that
   file's ONE writer; `coarse_bodies` is the one writer of the marked table. (from 0257)
2. The edges run without the land. Records that ask the land are answered by the bake's own land in the step "edges on the land"
   (`transform_edge_land.py`), never by a release's land in `data/world`. (from 0257)
3. The step's data files (`wall_kits.json`, the one-way words, the kit tables) are inputs of the Python step. (from 0295)
4. Piece keys are room keys (`overlay_keys()`, the one maker), never a bare map id; the values keep the file's map ids. An id with no
   room key stops the step, and so do two map ids on one key. (from 0257)
5. The pieces, with `K` the room key of a map id: `edge` `K(a):dir_a|K(b):dir_b` (one face `K(a):dir_a|`); `door` `K(room):dir`;
   `side_row` the edge's key; `frame` its id exactly; `world_moved` and `model` `K(room)`; `edge_table` `order`, `kit_table`,
   `models_inside`, `unplaced`, `meta`. `counts` is no piece. The edges' order is one piece, not a number in each edge. Kit
   facts stay inside the edge record. `edge_pieces.py` owns the layout (split, join, gz). (from 0257)
6. Results carry no input stamp. Equality is judged on the decompressed bytes; the .gz bytes are checked and reported. (from 0257)
7. **No door re-bake.** A hand door edit shows after the next bake. `test_transform_edges.py` forbids at ratchet 0: a door patch path,
   another writer of edges.json.gz, the old rooms mode, `carry_marks` outside coarse_bodies. A preview of an edge change runs
   the step (`preview_bake.sh` refuses `--rooms`). (from 0257)
8. The rooms layout step decides a door's look at layout time. That is a registered mirror of the edge step's rule, held equal by
   `edges_parity looks`, until the layout step is ported. The Godot steps that remain read a door's look through
   `src/shared/map/edge_doors.gd`, from the table. (from 0295)
9. The Python modules own the edge facts (`docs/contracts/facts.json`). (from 0295)

## Why
One rule in one language removes the producer and its parity burden, and an edit decides only its records.

## Consequences
- Refines ADR 0458 for the edges. How a step decides to run again: ADR 0459.

## Replaces
- 0257: D3's land rule (2), D5 (4), D6, D7 (5), D8 as superseded the same day (7), D9 (6), the piece table (5), the one writers (1), the
  forbids (7). Dropped: D1, D3, D4 and D10 (the Godot producer, deleted by 0295); D2 (its Godot worker); D11 (the release
  probe, deleted by [0273](archive/0273-a-release-bakes-into-its-own-folder-needs-bake-has-one-answer-and-a-go.md)); the list of deleted files;
  the check of the split against the Godot producer's bytes; the run costs.
- 0295: carried in 1, 3, 8, 9. Dropped: the deletion of `bake_edges.gd` and its comparison mode; the Godot sources kept as mirrors
  until the test helpers moved (none is left under `bake/edges/`).

## Sources
ADRs 0257, 0295; `bake/edges/`, `bake/edge_land/`; `tests/test_transform_edges.py`, `tests/test_edge_pieces.py`.
