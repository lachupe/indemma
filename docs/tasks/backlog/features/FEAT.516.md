---
id: "FEAT.516"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FEAT.516 — Piece store slice 2: edges as pieces, edges.json.gz from one Python exporter, the rooms mode and edges_merge deleted (option A)
## Goal and scope

Slice 2 of option A (ADR 0256), Fable's plan storage bake-model/SLICE2-PLAN.md (D1-D11), recorded in ADR 0257. The edge step's
table becomes pieces of the store: the producer (bake/steps/bake_edges.gd, rules untouched) computes the whole map as today into a
scratch file (`--emit`), bake/transform_edges.py splits it (bake/edge_pieces.py), puts the pieces read-on-write and exports
edges.json.gz from them, byte-equal to the producer's own file. The door re-bake becomes a difference of two tables
(bake/edge_patch.py); the rooms mode (EdgeTable.patch(), touched_faces(), `--rooms/--whole/--base`, write_patch()),
tools/edges_merge.py and preview_bake.sh's `--rooms` are deleted.

Owned paths: bake/edge_pieces.py, bake/edge_patch.py, bake/transform_edges.py, bake/transform.py (prepare hook),
bake/steps/bake_edges.gd, src/shared/rooms/edge_table.gd (two functions deleted), tools/edges_bake.sh, tools/door_rebake.sh,
tools/preview_bake.sh, bake/coarse_bodies.py (`carry`), tools/edges_proof.py, the tests named below.

Fact and owner: `exit.record` and `way.side` (docs/contracts/facts.json): the record data/world/edges.json.gz has one writer, the
export of bake/transform_edges.py (the marked table: bake/coarse_bodies.py extras()/carry). Deciders unchanged (EdgeWays, WaySides).

## Acceptance

- The step into an empty store gives the producer's own bytes (tools/edges_proof.py proof 1); incremental == cold == the edited map's
  emit for a moved room and a words edit; people, facts, edges in three orders give the same three exports.
- Rule tests on made-up tables: every scripted edit incremental == cold == join(split()); the journal lists exactly the changed
  pieces; an equal run moves no seq; an id with no room key or a producer exit 1/75 changes nothing and writes no file.
- One writer of edges.json.gz, the rooms mode and edges_merge gone (tests/test_transform_edges.py OneWriter, ratchet 0).
- No map hash, no input stamp on a stored result; no edge rule file changed.

## Validation

Python: tests/test_edge_pieces.py, test_edge_patch.py, test_transform_edges.py, test_door_rebake_sh.py, test_preview_bake.py,
test_bake_manifest.py, test_bake_stale.py; Godot: tests/door_rebake_smoke.gd. Real map: `python3 tools/edges_proof.py` (Godot,
one slot, 4 runs at B, 3 at C). Then the whole Python suite vs origin/main; quick_gate by the coordinator; NEEDS BAKE expected
(the edges code entry changed).

## Decisions and evidence

- Fable decides D1-D11 (ADR 0257).
- worker decides: join(pieces, keys) takes the map's keys too (door/world/model piece keys are room keys; the file's keys are map ids).
- worker decides: edge_patch compares by the files' own keys (both tables are of one map), so its CLI needs no map.
- worker decides: tools/door_rebake.sh is KEPT (plan D8), not deleted as the coordinator asked for a retired editor: a live caller
  exists. OverlayDocument.save (src/runtime/app/overlay_document.gd:105) calls DoorRebake.on_saved, which runs tools/door_rebake.sh
  on every overlay save that changed a room's door fields; the props editor (OverlayEditor) is still built by start_controller.gd and
  main_menu.gd. Only the geometry editor was retired (FEAT.364). Deleting it means deleting the props editor's door hook and the
  client's patch layer (EdgeWays.lay_patch(), lay_refit()): a decision for the user, not this slice.
- worker decides: manifest GODOT_CODE["edges"] gains bake/transform_edges.py, edge_pieces.py and store.py (what shapes the export's
  bytes), not edge_patch.py (the door re-bake only; no bake reads it). Edges stays a Godot step for stale.py (judged by the probe).
- worker decides: the forbid allows bake/coarse_bodies.py as a whole (extras() and carry() share one writer, write_marked()).
- worker decides: preview_bake.sh `--area` keeps naming the capture's rooms; `--rooms` is refused with one line.
- worker decides: the producer prints its parts' times on its last line (load, table, facts, checks): plan section 9 (3).
- Fable's review of slice 2 (storage bake-model/FABLE-REVIEW-S2.md): F1 the door patch treated the land bake's gem marks as
  differences (42 faces, 21 gem ways on every patch against the kept file): edge_patch now marks the emit with gem_fronts.apply()
  (the owner) and ignores coarse_bodies.MARKS only (imported, no copy); `--map` is required. S1 tools/edges_proof.py has no proof 1
  (the old --out is gone; default 2,3,4). S2 two map ids on one room key stop split/join. S3 the step checks join(split(emit)) ==
  the emit's bytes every run (NotTheEmit, exit 1).
- The user, 2026-12-05, verbatim: "Retire it" (the door re-bake with the props editor's door hook). Done on this branch: deleted
  tools/door_rebake.sh, bake/edge_patch.py (+ tests/test_edge_patch.py, tests/fixtures/door_patch_pair.json), bake/side_refit.py and
  `side_compose refit` (+ its tests), src/runtime/features/edit/door_rebake.gd and the hook in OverlayDocument (save, rebase, poll),
  the client's patch layer (EdgeWays.lay_patch(), lay_refit(), refit_header(), patched_faces(), PATCH_PATH, use_baked()'s patch
  path; SidePieces.look_of()'s refit), EdgeTable.base_of(), tests/door_rebake_smoke.gd, tests/test_door_rebake_sh.py. A door edit
  takes effect at the next bake. Forbid: tests/test_transform_edges.py (ratchet 0). ADR 0257 D8 superseded. The decisions above about
  door_rebake.sh / edge_patch (kept, F1) are history.
- Evidence: storage bake-model/SLICE2-STATE.md (proof output, SHAs).

## Handoff / resume

Updated: 2026-12-05 (Europe)
Commit: see the branch head (feat/piece-store-s2); A f2e02f381, B c98a05655, C 752fe2f87
Implemented: A edge_pieces/edge_patch; B transform_edges + prepare hook + tools/edges_proof.py; C the switch, deletions, forbid, ADR 0257.
Validation: tools/edges_proof.py (storage bake-model/edges-proof, edges-proof-C): proof 1 cold == bake_edges.gd --out byte for byte
  (88,354,349 bytes, .gz equal); at C the step's cold export == B's byte for byte; proof 2 (room 11998 1N) incremental == cold == emit,
  journal 7 pieces (6 edges + order), at B and C; proof 3 (words: 1003:east thicket sentence) incremental == cold == emit, journal 4
  pieces, at B and C; proof 4 people/facts/edges in three orders: the same three files, at B and C. tools/door_rebake.sh --rooms=8186
  with a door_sizes overlay: exit 0, patch empty (8186 has no door: its edges equal the base, as the emit with that overlay).
  tests/door_rebake_smoke.gd green (23 checks); whole Python suite 515 modules, 0 failed.
Next action: the coordinator's quick_gate (NEEDS BAKE expected: manifest GODOT_CODE["edges"] changed) and landing bake
Review fixes (F1, S1-S3): tools/door_rebake.sh against the KEPT data/world/edges.json.gz: a no-op overlay -> empty patch (0 faces;
  before F1 the same compare gave 42 faces, 21 gem ways); door_sizes east 0.6 on 1003 -> faces 1003:east and 1004:west only, both
  doors 0.6, one edge (storage bake-model/edges-proof-F1). Touched Python modules green.
Blockers / unverified: none
