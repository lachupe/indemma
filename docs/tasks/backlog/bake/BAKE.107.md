---
id: "BAKE.107"
kind: "bake"
status: "open"
priority: "P0"
area: "perf"
renamed_from: ["PERF.48"]
owner: "unassigned"
---

# BAKE.107 — The world bake much faster: cave shell pooled, exact savings, empty-reach landings bake nothing, content keys, C++ where it keeps bytes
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
Branch: perf/bake-speed-c0 (steps 1 and 2 of the order below: H0 and C0), commits e50410b0a (H0) and 8c3bdbaff (C0); perf/bake-speed-pool (step 3)
Implemented:
- H0: `tools/cave_shell_identity.py` (make / check / show; tests/test_cave_shell_identity.py). Reference from main ef6f80f30 in
  `<storage>/cave-shell-identity/reference.json` (copy `reference-ef6f80f30.json`): 7 frames, 439 blocks. After a world-changing
  cave shell landing (FEAT.453's CSH6), remake it on the new main: `python3 tools/cave_shell_identity.py make --force`. For a
  switched swap (C1b): `make --env SWITCH=0`, `check --env SWITCH=1`.
- C0: bake/cave_shell/field.py, the review's four savings (room outline numbers once a field, vast() early out, one clearance()
  per distance(), a patch's common part once).
Validation: `check` IDENTICAL on all 7 frames (every unpacked and packed block, header row, zones; seed 0), quick set also seed 1.
CPU seconds, one core, arch shared with other sessions (load 7-10):

| Frame | Before (ef6f80f30) | After C0 | Ratio |
|---|---|---|---|
| space:goblin-town | 276.6 | 171.5 | 0.62 |
| space:moria | 272.2 | 202.3 | 0.74 |
| space:the-old-orc-caves | 7.6 | 5.3 | 0.70 |
| space:dark-cave | 4.0 | 2.5 | 0.63 |
| space:sloping-corridor | 1.5 | 1.3 | 0.88 |
| space:the-zaugurz-outpost | 3.1 | 2.0 | 0.62 |
| space:the-last-bridge-fortress | 3.1 | 2.2 | 0.70 |
| total | 568.2 | 387.1 | 0.68 |

`bake/stale.py`: stale from planes (code:planes and code:world, bake/cave_shell/field.py): the code key sees the change; the
world is byte-identical on the frames checked, a full cave_shell.bin compare comes with the package bake.

Step 3, A1+A2 (branch perf/bake-speed-pool, on perf/bake-speed-c0): the cave shell in a task pool (bake/cave_shell/step.py).
- A frame of at least SPLIT_ROOMS (100) edge-table rooms is baked as tasks: frame_prep() (load, then ways up seated a storey at a time in
  the storeys' order, a copy of way_spots kept per storey), plan_part()s of 25 rooms joined in the parent, then per storey a tiles_task(),
  a rooms_task() and one secret_task() per hidden way; a smaller frame is one whole_task() running the same functions in turn. Largest
  first by a heap the parent feeds as workers free up (not ctx.pmap's chunks); the big frames' chains rank before the small frames.
  The parent alone places blocks, in wave_frames() order, then storey, hidden ways, tiles, formations, fields; a door's clearance is its
  hidden way's (place.secrets order), else its storey's. In turn (one worker) every frame is one task: no work made twice.
- Workers: BAKE_JOBS, lowered so MemAvailable keeps GODOT_SLOT_GB (8) for a capture Godot, at 1 GB a worker; the pool forks only where
  numpy loaded with one thread (FORK_SAFE: the forked OpenMP hang). in_bake() runs the step in its own process (`python3 -m
  bake.cave_shell.step`), so the pool forks from a ~0.4 GB process, not world_bake's.
- Proof (H0, `<storage>/cave-shell-identity/reference-all-c0.json` from C0's serial whole step, and the 7-frame reference):
  all 602 frames IDENTICAL with 12 workers, with 6 and in turn; the 7 frames IDENTICAL with 12 workers and in turn (seed 0), the quick
  set with 8 workers and seed 1; in_bake() end to end gave cave_shell.bin and play_zones_cave.json byte-equal to C0's serial step.
- Timings, arch shared with other sessions (load 3-15 during the runs, so walls vary by about 20 %):

| Run | Wall | CPU | Peak memory |
|---|---|---|---|
| Whole step, C0 serial (before) | 522.3 s | 520.7 s | 0.67 GB RSS |
| Whole step, pool 12 workers | 108.6 s (first split), 119.1 s (load 13), 139 s via in_bake (load 15) | 1167-1218 s | 2.95-3.00 GB PSS |
| Whole step, pool 6 workers | 129.3 s | 766 s | 1.65 GB PSS |
| 7 frames together, 12 workers | 62.8 s (78.5 s before the plan and storey splits) | 673 s | 2.44 GB PSS |
| 7 frames alone, in turn | 380.6 s (C0 387.1 s CPU) | 376.3 s | 0.46 GB PSS |

  12 workers beat 6 by about 16 % on 6 cores and 12 threads; the CPU sum doubles from the shared cores. The critical path is goblin-town's
  storey 0 tiles task (mesh.build, 65-97 s under load); the whole step is near CPU / workers, so further cuts are per-task work.
Next action: hand-over of perf/bake-speed-pool; after FEAT.453 lands, rebase both branches and remake the references (`make --force`;
  the all-frames one: run C0's step serially, `make --from-bake DIR --reference ...-all.json`). Then step 4.
Blockers / unverified: the stage-2 resume miss (plan F5); timings on a quiet machine.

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
8. C1b (the user, 2026-12-01: "Well, call numpy from c++, if its not slowing us down much"): a C++ kernel for the cave field where
   exp, ** and arctan2 come from numpy-identical routines: either batched numpy ufunc calls on whole arrays, or numpy's own
   SVML-derived AVX-512 code linked into the kernel; never per-element Python calls. Built with -ffp-contract=off and no fast-math.
   Proof: a parity test on 10^8 values per function, plus H0 (`tools/cave_shell_identity.py make --env SWITCH=0`, then
   `check --env SWITCH=1`).
9. T1: every package logs the bake time per stage, and the landing report flags a stage that grows more than about 20 %; each stage
   gets a time budget. Measured from the package logs: the daily average went from 19 to 44 min between 11-24 (the cave shell entered
   the release bake) and 11-29.
Expected: a full release from about 37 to about 24-25 minutes after steps 1-3; the typical-landing target (at most 900 s) also needs
steps 5-6 and the later incremental slices.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: perf/bake-speed-c0
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Note 2026-12-31

Measured on bake1231b (31 December), where nearly every step ran anew: 43 steps, 2,252 s. The target of this ticket, a full release bake in at most 1,200 s, is NOT met; the start was 2,260 s (s1201i, 1 December). The fastest nearly full one in the kept logs: 1,981 s (nb5-1228, 45 steps, 28 December). 1,120 s (wide1230, attempt 8, 30 December) kept results: step 3 took 12 s, 7k 39 s, 8f 38 s. Gained since 1 December: the cave shell about 820 to 255 s, the edges about 205 to 128 s. Processor seconds over seconds on 12 cores: step 5 1,295 over 502 (2.6 cores), 5h 440 over 150 (2.9), 6w 272 over 91 (3.0), 7s 541 over 141 (3.8), 3 526 over 128 (4.1), 7k 1,798 over 255 (7.0), 8f 1,822 over 263 (6.9). The review of the same day first proposed to close this ticket; that was wrong, it stays open.

## Note 2026-12-31

Study of the land step, 31 December 2026 (asked for by the user, no bake): <storage>/topics/land-step-1231/STUDY.md. Step 5: about 350 of 502 s run on about one core (estimate from the log's clocks); the longest such stretches are the join 65 s, crags and blades 28 s, room planes 27 s, land_sides 25 s, coarse_bodies 23 s. New steps since 1 December take about 720 s and used up the gains. Estimated reach: 5 and 5h from 652 to 510-590 s; with BAKE_STEPS=2 (BAKE.200, built, its trial with 1 and 2 never made, arch runs 1) the whole bake 2,252 to about 1,800-2,000 s. 1,200 s needs another 600-800 s from 8f, 7k, 7s, 3 and 6w. No code changed yet.
