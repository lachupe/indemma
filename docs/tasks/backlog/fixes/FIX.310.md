---
id: "FIX.310"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.310"
owner: "unassigned"
closed: "2026-10-28"
---

# FIX.310 — BAKE.10 Bake speed: planes prototype mode deleted, word cliffs culled, a tile's commit patches only its window

From the 2026-10-28 review, FEAT.133 item BAKE.10, and the bake monitor's finding M1
(mume3d-knowledge/proposals/review-2026-10-28/bake/monitor-2026-10-28.md).

## Goal and scope

The bake's outputs stay byte-equal while these steps get faster:
- The tiles' measures are off in the stage, and solve and wait seconds are recorded per tile (planes_faces.json).
- The lines the word-cliffs step doesn't need are culled.
- The planes prototype mode is deleted.
- A tile's commit patches only its window. Before, it reblended the whole fine array and re-read classes.bin and
  cuts.bin for each of the 65 tiles.

## Acceptance

- bake/compare.py reports EQUAL on all 25 files in four runs from the base bake's (ae3f718e7) snapshots: stage
  1 (`--from-stage planes`) and stage 2 (`--from-stage write`).
- tests/test_bake_speedups.py: 19 tests, among them the sheet beds over a window, the undo of a failed patch, and the
  flushed live files written whole.

## Validation

- tools/quick_gate.sh passed: 52 Python modules.
- Timings (storage/tmp/bake10/): commit 34-44 s down to 9 s per stage; stage 1 wall 173 s down to 153 s (quiet
  machine) and 238 s down to 166 s (under load). About 40-50 s saved a release.

## Decisions and evidence

M1 (b), the four-colour tile order, was measured but is not in this change:
- Measured on stage 1: tiles 86 s down to 38 s, stage 153 s down to 125 s, most at once 3
  up to 12. That is about 95 s a release.
- But 13 of 25 files differ slightly: side facts met 529 to 536, pits 58 to 56 hollows.
- 12 tiles at once tripled the solving CPU (92 s to 329 s), not yet explained.

- 2026-10-28: not to be confused with FEAT.150 (PERF S1, the client's LandBake re-baking only touched chunks);
  BAKE.10b stays in this record's hand-off.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: fix/bake10b-order @ 18eada836, plus this record (not landed).
BAKE.10b, the byte-equal route, is built:
- planes_faces_stage.tiles_side_by_side() starts a tile once the tiles near it before it (within 2 * reach) are
  committed and commits each result as it comes back, not in tile order.
- bake/tile_order.CommitOrder records what each commit appends and inserts. After the tiles it puts the reaches' ids
  (water.json reaches, steps, rooms; water.bin's runs), the steps' order and the inserted dict keys back in tile order.
  The dicts are water rooms, heights fixed, surface banks, SOLVED, the rooms seen and the massifs', cliffs' and steps'
  stashed planes. The report rows are written in tile order.
- The premise: two tiles that are not near each other never write the same room (rooms belong to a tile by their
  middles; a window reaches 6 cells past its tile, the near rule 20).
- Proof (storage/tmp/bake10b/): a main trial at 4775ea890 (release.sh --snapshots). Then `--from-stage planes` from
  its snapshots, with main's code (ref-a, ref-b, s1-ref) and this branch's (new-a, new-b, s1-new). compare.py: all
  25 world files the same in stage 2 (twice) and stage 1. 24 of them are byte for byte the same; planes_faces.json
  differs only in its timings. manifest.json differs only in the code hash.
- Timings, stage 2: tiles 85.5 and 88.2 s down to 48.9 and 48.7 s; stage wall 154 and 159 s down to 125 and 117 s;
  most at once 3 up to 5; waiting 73-75 s down to 34-35 s. Stage 1: tiles 85.1 s down to 51.0 s; wall 157 s down to
  119 s. About 70-80 s saved a release.
- Test: tests/test_bake_speedups.py OutOfOrderCommit (synthetic tiles: out-of-order commits plus renumbering equal
  the loop's documents, key order included; it fails without the renumbering). TilesSideBySide now checks that the
  commits respect the dependencies. quick_gate passed (53 Python modules).
Next action: the integrator lands fix/bake10b-order. Left: the row-major tiles allow a wavefront of 5 at most (a
tile waits for its west and north neighbours). More needs another tile order, which changes the outputs (the
four-colour order, 38 s), or smaller tiles.
