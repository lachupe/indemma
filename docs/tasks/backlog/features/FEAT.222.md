---
id: "FEAT.222"
kind: "feature"
status: "open"
priority: "P2"
area: "tools/bake"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 676089acf (2026-11-10) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.222 — One preview bake: bake into scratch, run one named test or capture, verify later on the same output
## Goal and scope

The user, 2026-11-09 (via the coordinator), about speed: "We should have a trial or preview bake mode, which does not execute any
tests. Just bake, start up the instance and check or run required one test - if the development went properly and desired result
is present, and only if so, run a bake tests suite."

One entry point, `tools/preview_bake.sh [--steps=edges,sides,...] [--test=NAME | --capture=ROOM:DIR] [--verify]`:
- bakes the named steps (or what the branch's changes make stale) into the worktree's scratch, never data/world or the store;
- skips the bake's verify and every suite;
- runs the one named smoke, or an off-screen capture, on the scratch output and prints where everything went;
- `--verify` later runs the bake's checks (and the bake suite) on the SAME scratch output, so passing preview output never needs a
  second bake.
It takes a Godot slot and yields to the package lock. The older trial paths it replaces (bake/release.sh trial modes, the scratch
edge bake plus python side pass, worktree INDEMMA_SIDE_PIECES, quick_gate --auto's trial) are deleted or folded into it: one way.

## Acceptance

- A branch that changes a side rule: one preview_bake call bakes its steps into scratch and runs one named smoke against them in
  minutes, with no suite; `--verify` on the same output runs the checks without baking again.
- Nothing is written to data/world, the store or another worktree; the package lock is honoured.
- The replaced trial paths are gone or call preview_bake (listed in the hand-over with each user: land.sh, quick_gate, P2.2's
  scratch workflow, docs).
- A python test of the argument handling and the output layout.

## Validation

tests for the tool; one real preview of a side change (scratch edges + sides + a smoke), then --verify on it.

## Decisions and evidence

The user's words above; the coordinator's spec, 2026-11-09.

How trial and scratch bakes worked before this (file:function, users):
- `bake/release.sh --out=DIR` (trial = DIR other than data/world): no found refresh, no store push, keeps in
  `<storage>/release-keep/trials/<DIR name>` (incremental; `stale.py trial-keep/seed/prune-trials`), `--probe` (steps 3 and 6 into a
  scratch, verdict via `stale.py probe`; used by `land.sh` before deciding a bake, line ~396, and by `gate_auto.py run_probe`),
  `--run` refused under a package (exit 75) and serialised by the bake lock. Users: quick_gate `--auto` (trial block), people by hand
  (`docs/manual/found-and-bake.md`), land.sh only for the real release and `--probe`.
- `tools/quick_gate.sh --auto`: `gate_auto.py` plans a bake when `manifest.is_bake`; the block "A (bake)" ran `release.sh --run --out=$out/trial`
  (about 11 min, ending in step 10 `world_bake.py --verify`), then `MUME_WORLD_FINE=$trial tests/run_all.sh --tier=map --no-cache` and
  `gate_results.py compare`.
- `tools/land.sh` (bake path, ~l.388-426): `bake/stale.py` decides; `--bake` runs the gate, `release.sh --run --no-found`, `tools/props_bake.sh`,
  one commit, then the tests that read the world. `land_package.sh` wraps it under `godot_slot.sh --package`. This is the release: kept.
- P2.2's scratch workflow: `tools/edges_bake.sh --out=FILE` (bake_edges.gd, a Godot start) then the python pass
  `python3 -m bake.side_compose --edges --heights --out` and `python3 -m bake.side_pieces --world --edges [--sides] --out side_pieces.bin`;
  the client read the bin through `INDEMMA_SIDE_PIECES` (SidePieces.PATH_ENV) alone. edges.json.gz had no override (EdgeWays.PATH fixed).
- FEAT.205's `tools/sides_recheck.sh`: does not exist in this tree (not on main).
- `bake/stale.py`: the freshness answer (exit 0 fresh, 1 stale from stage S, 3 Godot code only: probe); `--json` gives inputs/code/knobs.
- `tools/world_bake.py --from-stage S [--snapshot-run]`: reruns the world bake from a kept snapshot (release.sh uses it for its incremental start).
- Pointing the client at non-store data: `MUME_WORLD_FINE=DIR` (BakeFolder, src/shared/map/bake_folder.gd) is the one folder for every
  world.json-named file; a folder without world.json loads no land. edges.json.gz and side_pieces.bin were the kinds with no (or a private) override.

What was decided:
- `tools/preview_bake.sh` is the one trial. Its output is ONE COMPLETE folder (the baked files real, the rest links into data/world), read
  with MUME_WORLD_FINE; steps edges, sides (compose + pieces on that folder), land (`release.sh --out --no-verify`, includes both). props is
  refused (writes data/overlays; the client has no override).
- Client override: `BakeFolder.named(file)`; `EdgeWays.use_baked()` and `SidePieces.read()` default to it. `INDEMMA_SIDE_PIECES` and
  `SidePieces.PATH` are deleted.
- `release.sh --no-verify` (trial only) added for the preview; the release always verifies.
- Replaced: quick_gate's trial block (now `preview_bake.sh --stale --verify`), INDEMMA_SIDE_PIECES, the by-hand edges+python recipe. Kept:
  release.sh `--out`/kept trials (the engine of the land step), `--probe` (land.sh, gate_auto), land.sh's release bake, `height_quick_world.sh`
  (the nightly `--bake=quick` variant, a different bake).

## Handoff / resume

Updated: 2026-11-10 12:15 CET
Commit: feat/preview-bake (see git log; pushed, not landed)
Implemented: tools/preview_bake.sh: steps edges, sides, land (default: what stale.py makes stale); `--then=<smoke>|capture[:ROOMS[:DIR]]`
is the one look (`--test`/`--capture` removed); `--rooms=ID,ID` / `--area=NAME` (MMapper <area>) limit the edge step only: bake_edges.gd
rooms mode with `--whole` (the whole-map tables kit_table, frames, world) and tools/edges_merge.py lays the patch into the shipped table,
falling back to the whole edge step where a room moved; the shipped land's coarse marks (`coarse`, `coarse_why`) are carried onto the
edge step's table (`edges_merge.py --marks`; before this the light preview composed every closed side fine). `--verify` clears its old
results first. The stale plan no longer reads "probe" when an input changed too (a height edit on a branch with Godot code changes
planned edges,sides). Docs: bake-pipeline.md "The preview bake" (what each step limits), mapedit-process.md "How to preview an edit",
tests-and-gates.md, AGENTS.md. Tests: tests/test_preview_bake.py (12), tests/test_edges_merge.py (5).
Validation: light preview `--steps=edges,sides --then=side_draw_smoke` PASSED (edges 219 s, compose 9 s, pieces 51 s, smoke 6 s; 285 s);
the full edge step plus carried marks is byte-equal to data/world/edges.json.gz in every key; the rooms preview `--rooms=8186,7625`
PASSED (edges_rooms 122 s, merge, compose 9 s, pieces 54 s, smoke 6 s; 194 s) and its merged table equals the shipped one in every key;
architecture_smoke ok. `--verify` on that output: 13 of the map tier's 138 smokes ran, all green, before the 30-minute tool limit
(the machine's slot queue was 6 deep); not run to the end. 
Notes: a folder without edges.json.gz loads no edge table (EdgeWays computes live): right under the one-folder rule (BakeFolder), and
every bake writer (release.sh trials, world_bake.py's coarse pass, the quick world) writes the file. The light path's side_pieces.bin
is close to, not byte-equal with, the release's (it composes on heights.json's floors, the release on the fine grid's).
Land step and capture, first runs (2026-11-10, after merging main; gates and three landing packages beside them): HS.20 (8260)
124.5 -> 125.0, `--rooms=8260 --then=capture:8260`, the kept trial's first run (full): land 1210 s (reading facts 6, settle+census 27,
edges 257, stage 1 559, ledges 20, stage 2 318, found land 18, manifest 5), capture 68 s after 1308 s queued behind package pkg-1111a:
2590 s, PASSED. Room 110531 x 68.25 -> 68.5 (layout_hand), `--rooms=110531 --then=capture:110531` (full: census and edges change):
land 1138 s (6, 20, 198, 541, 20, 318, 18, 4), capture 40 s after 1308 s queued behind pkg-1111b: 2490 s, PASSED. HS.20 again as the
only change since the kept trial: the heights-only fast path ran ("the hand's height statements alone changed"), land 1053 s
(6, 20, 217, 466, 20, 281, 19, 4), PASSED. Captures (copies in <storage>/tmp/feat222-captures/): 8260 a rock cone with the player on
its flat snow-topped summit above its neighbours; 110531 the farmland cell south-east of the Grey Havens beside its dry-stone wall line.
Both edits reverted; data/world untouched. Times in bake-pipeline.md "The preview bake" and mapedit-process.md "How to preview an edit".
Gate: quick_gate PASSED (4 of 4, python 135 modules), handover_check ok, on b6deeff9e (main merged). quick_gate notes "godot code
changed (3 scripts): unknown until probed": the edge step's code; the whole edge step plus carried marks was byte-equal to the
shipped table (above), so the landing package's probe should find nothing stale.
Next action: land (the landing package runs `tools/preview_bake.sh --verify`'s map tier as part of its own checks; --verify was not
run here, the machine was held by landing packages back to back). Follow-up worth a ticket: a land preview is 18-20 minutes whatever
the edit; the heights-only path saves about 2 (the edge step, most of stage 1 and stage 2 stay map-wide).
Blockers / unverified: the full `--verify` to the end.
