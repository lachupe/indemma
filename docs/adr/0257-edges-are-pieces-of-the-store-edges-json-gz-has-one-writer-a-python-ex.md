# 0257 — Edges are pieces of the store; edges.json.gz has one writer, a Python exporter; the rooms mode and its merge are deleted
Status: accepted; superseded in part by [0295](0295-the-edge-step-is-python-the-godot-edge-producer-is-deleted.md) (the Godot producer: D1, D3, D4, D10)
Date: 2026-12-05   Decided by: the user (Fable's decisions D1-D11 while the user slept); amends 0256
Tags: bake, architecture, store, edges   Tickets: FEAT.516

## The user's words
> Retire it

(2026-12-05, to the coordinator's question: delete the door re-bake together with the props editor's door hook.)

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
- **D1 Whole-map compute, per-piece compare.** (Superseded for the compute by FEAT.517 C, 2026-12-05, the user: "Transformers shall be allowed to read inputs they need and write outputs they deem as changed": the step computes the rooms its changed inputs wake, bake/transform_edges.py; D4's prepare() hook went with it.) Godot computes the whole table as today; the step splits it into pieces and puts them
  read-on-write, so the journal names exactly the edges, doors, side rows, frames that changed (what later slices wake on).
- **D2** No stdin/stdout Godot worker in this slice (one request a run; a dormant second path). Slice 2b, with its preconditions.
- **D3** (Made true for the land by FEAT.517, 2026-12-05, the user: "Lets try to break it and make the map reproducible": the producer read
  the last release's land from data/world; it now loads with no land and refuses otherwise, and the records that ask the land are
  answered by the bake's own stage-1 land in the step "edges on the land", bake/transform_edge_land.py, with the same LandAsk code.)
  Godot reads and writes no piece and no SQLite: it loads the map and overlays as before and writes the table to a scratch file
  the driver names (`--emit`, no default). It reports no file hash and the driver compares none.
- **D4** Godot runs outside the store's transaction: `prepare()` (bake/transform.py, optional hook) then one transaction of ingest,
  split, put, cursor and export.
- **D5** Piece keys are room keys (bake.keys.overlay_keys(), the one maker), never a bare map id; the values keep the file's map ids,
  so the export is byte-equal. An id with no room key stops the step.
- **D6** The kit facts stay inside the edge record (no kind of their own yet).
- **D7** The edges' order is one piece (`edge_table/order`), not a number in each edge (one insertion would change every later edge).
- **D8 (superseded the same day by the user: the door re-bake is retired).** Fable's D8 kept the props editor's door re-bake as a
  difference of two tables (tools/door_rebake.sh, bake/edge_patch.py). Asked whether to delete it with the props editor's door hook,
  the user answered: "Retire it". Deleted: tools/door_rebake.sh, bake/edge_patch.py, bake/side_refit.py (its entrances' refit) and
  `side_compose refit`, DoorRebake and its hook in OverlayDocument's save, the client's patch layer (EdgeWays.lay_patch(),
  lay_refit(), refit_header(), patched_faces(), PATCH_PATH, the patch path of use_baked()), EdgeTable.base_of(), their tests. A door
  edit takes effect at the next bake. tests/test_transform_edges.py forbids a door patch path coming back (ratchet 0). With it goes
  the one input stamp this branch still wrote (the patch's `base`).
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
- No door re-bake: a hand door edit shows after the next bake.
- A preview of an edge change runs the whole step (no `--rooms`).

## Sources
FEAT.516; storage bake-model/SLICE2-PLAN.md (D1-D11), PROOF.md (proof 4), FABLE-REVIEW-S1.md, SLICE2-STATE.md; ADR 0256.
