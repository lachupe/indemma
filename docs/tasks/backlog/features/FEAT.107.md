---
id: "FEAT.107"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.107"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.107 — Faster release bake: planes tiles side by side, stage 2 from stage 1's snapshot, cached stages

## Closing evidence

Closed 2026-10-29 as done: the proof d17bf5702 (EQUAL, 731 s vs 1315 s) is on main, 25 release bakes ran on it since 2026-10-24, bake/native.py and fineio.py carry it. Not run: the ThinkPad's BAKE_JOBS=1 bake (a note, not a blocker). Triage 2026-10-29 (critic-tickets TS-4).

## Goal and scope

The release bake (`bake/release.sh`) is the slowest step of a land change (about 24 minutes on the desktop) and halts
development (user, 2026-10-24). Make it much faster with byte-identical outputs. Owned paths: `bake/release.sh`,
`tools/planes_faces_stage.py` (the tiles' loop), `tools/machine.sh` and `tools/store_paths.py` (`BAKE_JOBS`), and the bake
modules a measured cut touches (bake/surface_resume.py, native.py, story_sweeps.c, story.py, mountain.py,
noise.py, fine_stage.py, surface_bake.py, planes_faces.py, room_planes.py, land_features.py). Design: [the bake pipeline](../../../current/bake-pipeline.md).

## Acceptance

- A release trial (`bake/release.sh --run --no-push --out DIR`) on this branch gives the same world files as one on main
  (`bake/compare.py`: EQUAL), and is faster; every cut lists its before/after seconds.
- `BAKE_JOBS` (machine.conf) sets the planes tiles' processes; the bytes do not depend on it (`tests.test_bake_speedups`).
- Machine limits come from machine.conf, scratch from `store_paths.scratch()`; no absolute paths committed.

## Validation

`python3 -m unittest tests.test_bake_speedups tests.test_world_bake tests.test_bake_snapshots`; the main-vs-branch release trial
compared with `bake/compare.py`; `tools/quick_gate.sh` (the Python modules the change names).

## Decisions and evidence

Proof: release trials on the desktop (`storage/tmp/bakespeed2/`): main 0196cec3c (main2, main3) against the branch: branch2
(5c1de6569) and branch3 (3969bac4d) EQUAL to main2's world (`bake/compare.py`, 24 files); main3 EQUAL to main2 too.
After merging main 6bdefec99: branch4 (d32809a1c) EQUAL to main4 (6bdefec99), 731 s against 1315 s (stage 1
445 / 631 s, stage 2 234 / 633 s). Earlier, against main 56162e73e: branch1 (95be98d9c, the first cuts) EQUAL. Each later cut was also held EQUAL from snapshots of
branch1's run (stage 1 and stage 2 `--from-stage fine_field`, the planes stage `--from-stage planes`).

| Step | main3 | branch3 |
|---|---|---|
| land bake (stage 1) | 670 s | 444 s |
| world bake (stage 2) | 634 s | 254 s |
| release, steps 2-8 | 1356 s | 752 s |

Where it went (profiles: cProfile of `--from-stage` runs; `planes_faces.json` `timing`):

- planes stage, twice a release: about 240 s; tiles in a chain (the north-to-south, west-to-east order makes each tile wait for its
  west neighbour; another order changes the bytes). Cuts: windows built ahead (`WindowsAhead`, 1 s a tile off the chain); the two
  whole-map `build_constraints` in BAKE_WORKERS (13 -> 4 s each; a deep compare of the context: the same values); `write_world`
  converts the grid once (3 full-grid conversions a tile); the stage in a fresh process (inside the bake's process the tiles took
  190-200 s, from a snapshot 114 s). Now: tiles 124 s, word cliffs 19 s, room planes 15 s, rest 15 s.
- story solve (Gauss-Seidel in Python), three solve stages in stage 1: 24-44 s each -> 1.7 s with `bake/story_sweeps.c` (C, same
  doubles, `-ffp-contract=off`; Python fallback; tests.test_bake_speedups StorySweeps).
- mountains' field, four builds a release: 46 s each; its noises (half) are functions of place alone: made once a process
  (`mountain.noises()`), `crags()` once not four times, `value_noise` in uint32 (a third faster, the same floats).
- stage 2 repeated stamping (about 60 s) and the surface (about 120 s): `--surface-resume` keeps both by the sha256 of their
  inputs (memo-less pickle) and the code; stage 2 reads them back (the ledges count only from the notch on).
- write stage zstd 19 (19 s, twice): level 3 when the planes stage rewrites the file anyway.

Assessed, not built:
- Incremental bake (re-bake only the tiles a few rooms touch): the heights come from map-wide solves (room_heights, the story's
  Gauss-Seidel, room_planes' CG), so one room's change moves floats everywhere, and each planes tile reads what the tiles before it
  wrote. A partial re-bake cannot be byte-identical with a full one; an approximate one would save most of the 12 minutes for a
  small edit but needs its own acceptance (a tolerance, not EQUAL). Not built.
- Measures off the tiles' chain: the region's report-only steps (measure_land, measure_cores, measure_named, measure_tilts, report;
  about 0.8 s of a tile's 2 s) could run after the tile's result is sent and committed: about 35 s a planes stage (70 s a release).
  The catch: a tile failing in its measures would then keep its new land, not the old; needs that edge settled first.
- Word cliffs (19 s a stage): `corridor_lines` and `grid_lines` are Python loops; a C kernel like the story's: about 25 s a release.
- The story's two trial passes still make the mountains' field and the fine grid (about 35 s each).

Numbering: the branch's commits say FEAT.105 (and before that FEAT.104, FEAT.98): main took each id first; this record is FEAT.107.

## Handoff / resume

Updated: 2026-10-24 05:00 CEST
Commit: perf/bake-speed (see the branch head)
Implemented: the cuts above, one commit each
Validation: release trials EQUAL to main 0196cec3c (branch3 3969bac4d) and to main 6bdefec99 (branch4 d32809a1c, 731 s vs 1315 s);
`tools/quick_gate.sh` at d32809a1c: PASSED (80 Python modules)
Next action: land on main (integrator); then the measures off the tiles' chain
Blockers / unverified: the ThinkPad (BAKE_JOBS=1, its own cc) not run; a release into data/world not run (only trials)
Proposed TODO / changelog text: the release bake 1356 s -> 752 s on the desktop, the same bytes (planes tiles side by side with their
windows ahead and in a fresh process, stage 2 reading stage 1's stamping and surface back, the story solve in C, the mountains' noises once)
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; proof EQUAL 731 s vs 1315 s; FIX.310 carried the follow-up (critic TS-4 upheld; the ThinkPad BAKE_JOBS=1 run is unrun)
