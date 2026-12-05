# 0257 — Edges are pieces of the store; edges.json.gz has one writer, a Python exporter; the rooms mode and its merge are deleted
Status: accepted
Date: 2026-12-05   Decided by: the user (Fable's decisions D1-D11 while the user slept); amends 0256
Tags: bake, architecture, store, edges   Tickets: FEAT.516

## The user's words
> Consult with fable and implement this switch, please. Be careful, but persistent

> results do not have to know which inputs exactly caused them

> We should never reference the map hash

> Name should be ID and never searched or matched in any other waz but exact ID match

(2026-12-05 morning, on the editor's door re-bake becoming slower:) "which editor?! We retired the editor. Why would it get slow in the
end ouf our conversion really? I guess all is ok".

## Context
Slice 2 of option A (ADR 0256). The edge step (bake/steps/bake_edges.gd: EdgeWays, EdgeTable.build(), KitFace, FrameGeometry,
WaySides) wrote data/world/edges.json.gz itself, and had a second "rooms mode" with a declared reach (EdgeTable.patch() over
touched_faces()) for the hand door re-bake and the preview's `--rooms`, laid into the whole table by tools/edges_merge.py. Proof 4
(storage bake-model/PROOF.md) showed the edge rule local only with the map-hash stamps held by hand; slice 1's review showed a per-call
reach breaking on run order and on untracked inputs; FIX.924-928 are about to change pairing and doors.

## Decision (D1-D11: Fable decides)
- **D1 Whole-map compute, per-piece compare.** Godot computes the whole table as today; the step splits it into pieces and puts them
  read-on-write, so the journal names exactly the edges, doors, side rows, frames that changed (what later slices wake on).
- **D2** No stdin/stdout Godot worker in this slice (one request a run; a dormant second path). Slice 2b, with its preconditions.
- **D3** Godot reads and writes no piece and no SQLite: it loads the map and overlays as before and writes the table to a scratch file
  the driver names (`--emit`, no default). It reports no file hash and the driver compares none.
- **D4** Godot runs outside the store's transaction: `prepare()` (bake/transform.py, optional hook) then one transaction of ingest,
  split, put, cursor and export.
- **D5** Piece keys are room keys (bake.keys.overlay_keys(), the one maker), never a bare map id; the values keep the file's map ids,
  so the export is byte-equal. An id with no room key stops the step.
- **D6** The kit facts stay inside the edge record (no kind of their own yet).
- **D7** The edges' order is one piece (`edge_table/order`), not a number in each edge (one insertion would change every later edge).
- **D8** The door patch is a difference of two tables, not a reach: tools/door_rebake.sh runs the producer whole with the hand
  overlay, bake/edge_patch.py marks the emit as the land bake marks the kept file (the gem fronts, bake/gem_fronts.py apply(); Fable's review of slice 2, F1) and gives every face whose edge or door differs from the kept file (the coarse marks ignored, coarse_bodies.MARKS). Exact by
  construction, also when a room moved. It does not touch the store. The patch's `base` (sha256 of the kept file) stays: it is the
  client's check, not a map hash (FIX.936 later). Kept, not deleted: the props editor's save still calls it (DoorRebake from
  OverlayDocument); only the geometry editor was retired (FEAT.364). Cost: about 4 minutes instead of 2.3.
- **D9** Equality is judged on the decompressed bytes; the .gz bytes are checked and reported (they depend on the zlib build).
- **D10** The file names stay: bake/steps/bake_edges.gd, tools/edges_bake.sh, the step's title "edges".
- **D11** The release probe stays: bake/stale.py's hold-by-content is the bake's one freshness answer; the probe now also updates
  the store, harmless (ADR 0256 D4).

Pieces (step `edges`, one call `map`, REACH whole map; `K` = the room key of a map id):
`edge` `K(a):dir_a|K(b):dir_b` (one face `K(a):dir_a|`); `door` `K(room):dir`; `side_row` the edge's key; `frame` its id exactly;
`world_moved` and `model` `K(room)`; `edge_table` `order`, `kit_table`, `models_inside`, `unplaced`, `meta`. `counts` is no piece.
bake/edge_pieces.py owns the layout (split, join, gz); bake/transform_edges.py is the step and the ONE writer of the step's
edges.json.gz; bake/coarse_bodies.py the one writer of the marked table (extras(), and `carry` for a preview).

Deleted (principle 1): bake_edges.gd's `--rooms`, `--whole`, `--base`, `write_patch()` and its default output path;
EdgeTable.patch() and touched_faces(); tools/edges_merge.py and its test; preview_bake.sh's `--rooms` (refused). Forbidden at
ratchet 0 by tests/test_transform_edges.py: another writer of edges.json.gz, the rooms mode, carry_marks outside coarse_bodies.

## Why
One edge rule, run whole: nothing to declare, so nothing can be under-declared when the rules move (FIX.924-928) or when the order of
runs changes (slice 1's F1). The per-piece compare still gives the exact change list; the per-side producer waits until the load and
the sides() pass are separated (the producer now prints its parts' times) and space ids are stable.

## Consequences
- The step's output is byte-equal to the producer's own file (tools/edges_proof.py, proof 1 at commit B) and checks it every run:
  join(split(emit)) must be the emit's bytes, else the step stops. Two map ids on one room key stop it too; each bake pays the ingest and the put
  of about 125,000 pieces (about 45 s cold, less when few change) and the store grows by the table (about 0.5 GB a checkout).
- The door re-bake takes the whole edge step (about 4 minutes instead of 2.3) and is exact where a room moved.
- A preview of an edge change runs the whole step (no `--rooms`).

## Sources
FEAT.516; storage bake-model/SLICE2-PLAN.md (D1-D11), PROOF.md (proof 4), FABLE-REVIEW-S1.md, SLICE2-STATE.md; ADR 0256.
