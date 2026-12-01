---
id: "PERF.48"
kind: "perf"
status: "open"
priority: "P0"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.48 — The world bake much faster: cave shell pooled, exact savings, empty-reach landings bake nothing, content keys, C++ where it keeps bytes
## Goal and scope

The user, 2026-12-01: "Assign an agent to write a plan and a PERF 0 ticket to do all 3 points. Use fable advisor." The three points
(the coordinator's answer to "What may be done about this two? C++, parallel processing"), plus a fourth:

1. Rebuild only what changed. The bake knows the touched set (touched2.json, `--planes-tiles-from`, `--incremental-from`,
   bake/planes_keep.py, bake/reach.py), yet s1201c (`reach: 0 rooms, 0 rects`, only project.godot changed) baked 2907 s and s1201k (the
   Indemma rename: no world change meant) went full because bake/paths.py is in every Python stage's code key.
2. Run the work on all 12 cores (bake/ctx.py `_pool`, `machine_workers()`/`machine_jobs()`, BAKE_WORKERS/BAKE_JOBS in machine.conf),
   above all the cave shell (bake/cave_shell/step.py run(): 602 frames in one loop, ~820 s on one core, measured below).
3. Move hot Python loops to C++ where the profile shows number-crunching (the pattern: bake/native.py with surface_kernels.cpp,
   mountain_kernels.cpp, story_sweeps.c; parity flags, the same bytes as the Python loop).
4. Key the Godot steps' code by content, not bytes (bake/manifest.py `_code_sha`/`_file_sha`, `code_keys()`): a comment-only or
   project-name-only change of src/shared/*.gd or project.godot must not ask for a probe or a bake.

Where the time goes now (s1201i, release 2260 s; s1201k measured live; evidence in the plan, F1-F12): edges [4] ~205 s (Godot, one
thread); stage 1 [5] ~535 s (start-up and 2 story trial passes 132 s, surface 66 s on 5 cores, planes 217 s); stage 2 [7] ~1335 s, of which the cave
shell ~820 s and side pieces ~90 s after the planes stage, and a stage-2 resume that misses every time (~90 s); verify [10] 51-309 s.

Owned paths: bake/cave_shell/step.py (+ a small parallel driver), bake/release.sh, bake/stale.py, bake/reach.py, bake/manifest.py,
bake/code_stages.py, bake/surface_resume.py, bake/fine_stage.py, tools/world_bake.py (planes_stage after-planes), bake/native.py and new
kernels, bake/verify.py; tests beside them. Not: what any stage computes (every slice keeps the world byte-identical).

## Goal numbers

| Case | Now | Target |
|---|---|---|
| Full release bake on arch (all stages stale, steps 2-11) | 2260 s (s1201i), 2214 s (s1201k) | at most 1200 s (stretch 900 s) |
| Typical landing (reach bounded: some found.json rooms, hand layers) | 2400-3000 s (s1129p, s1201b) | at most 900 s (stretch 600 s) |
| Landing whose reach is empty (s1201c type: Godot bytes or settle header changed, 0 rooms) | 2907 s | under 300 s (probe and manifest only) |
| Comment/name-only change of Godot code | probe ~250 s or a bake | no probe, no bake (fresh) |

Package total (~54 min today) should fall to ~30 min for a typical landing.

## Acceptance

- Byte-identical world: each slice's bake of the same inputs gives every output file of data/world with the same sha256 as the bake
  before it (`python3 bake/compare.py OLD NEW` EQUAL, or the manifest's `outputs` sums compared), on one full release-style bake and,
  for the incremental slices, also against a full bake of the same tree (the incremental result must equal the full one).
- The same bytes at any worker count: the parallel slices are run with BAKE_JOBS=1 and BAKE_JOBS=12 and compared.
- Timings recorded per slice in this record (step times from land.log/stepN.log and the `clock after the planes stage` line),
  before and after, on arch with no other bake running.
- Memory: peak RSS of the bake (all its processes) recorded; with 12 cave-shell workers it stays under 12 GB so a capture Godot (~7 GB)
  still fits in 30 GB; the worker count follows a memory budget (BAKE_JOBS and free RAM), never more than the machine holds.
- An empty reach bakes nothing and is proven equal: the s1201c-type case gives the kept world plus a rewritten manifest, and a full bake
  of that tree is byte-identical to it.
- A comment-only edit of a reached .gd file and of project.godot's config/name leaves `bake/stale.py` fresh (exit 0), with a test.

## Validation

- Per slice: `bake/release.sh --run --no-push --out DIR` (trial) on the slice's branch and on main at the same inputs, then
  `python3 bake/compare.py` on the two folders; the unit tests beside each changed module (tests/test_cave_shell*.py,
  tests/test_bake_compare.py, tests/test_code_stages.py, tests/test_world_bake.py, tests/test_bake_snapshots.py, the kernels' parity
  tests as for story_sweeps/mountain/surface).
- The gate: `tools/quick_gate.sh` with the bake tier the changed files pick; one landing package with a real release bake per landed
  slice group, its land.log step times compared with s1201i/s1201k.
- Workers never bake on their own: trials go through the coordinator's slots (one bake at a time on arch, never during a capture).

## Decisions and evidence

- Plan with measurements, slices, order and risks: `[docs/tasks/bake-speed/plan.md](../../bake-speed/plan.md)` (a Fable adviser reviews it).
- Logs: `<storage>/packages/s1201i/land.log`, `s1201k/land.log`; keep folder
  `<storage>/release-keep/20261201-054908.F9zB/` (step5.log, step7.log, runs/*/run.json); the older stage 2 log
  `release-keep/20261130-163128.lf4G/step7.log:202`.
- Earlier work this builds on: FEAT.107 (faster release bake, done: planes tiles side by side, stage 2 from stage 1's snapshot),
  FEAT.182 (planes tiles in parity order, open), docs/current/bake-pipeline.md "The faster release".

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none (draft outside the repository)
Implemented: nothing; plan written.
Validation: n/a
Next action: Fable review of the plan; then slice A1 (cave shell frames in parallel).
Blockers / unverified: the ID freeze (file after RENAME DONE); the stage-2 resume miss's cause is not yet found (plan F5).

## Order after the Fable review (2026-12-01, docs/tasks/bake-speed/fable-review.md; supersedes the plan's order)

1. H0: byte-identity harness (per-block digests of the cave shell, a kept reference; a slice proven on a few frames in minutes).
2. C0: exact Python savings in bake/cave_shell/field.py (room_shape constants once per room, vast() early out, one clearance()
   per distance(), a secret patch's shared work): an estimated 35-45 % of the cave shell, no byte changed.
3. A1+A2: the cave shell in a worker pool, largest first (not ctx.pmap's contiguous chunks), big caves split by storey and hidden
   way; seat_ups seated in today's storey order in the parent; workers by free memory (room for a capture Godot). Arch is 6 cores
   / 12 threads: expect 7-8x.
4. The stage-2 resume miss and Godot code keyed by content (split bake/paths.py first; empty reach bakes nothing).
5. B1: the cave shell kept per frame, keyed by the loaded place's digest plus a toolchain stamp, in a cache shared across packages.
6. The edge bake (205 s each release) profiled and threaded; verify in parallel.
7. C++ (the user's third point) moves to the planes join and the edge bake after a profile. NOT the cave shell: on arch numpy's
   exp, ** and arctan2 differ from libm in about 5 % of values (measured), so a cave-shell kernel cannot keep the world identical.
Expected: a full release from about 37 to about 24-25 minutes after steps 1-3; the typical-landing target (at most 900 s) also needs
steps 5-6 and the later incremental slices.
