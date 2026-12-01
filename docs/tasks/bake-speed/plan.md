# Bake speed plan (PERF draft "p-bake-speed", provisional; ID freeze)

Written 2026-12-01 by a planner session on arch, read-only. Findings are appended as found; the plan proper is below them.

## Findings log (as found)

F1. Stage 2's "planes" stage is NOT mostly the planes solve. Its clock line (release-keep/20261130-163128.lf4G/step7.log:202):
    `clock after the planes stage: planes_faces_stage 263.0s x1.6, paint_after_planes 30.8s x4.3, vertical_ways 7.1s x0.7, cover_stage 10.4s x1.0, side_pieces.after_planes 909.9s x1.0`
    Other runs: side_pieces.after_planes 971.7 s and 999.0 s (grep over storage logs). Stage 1 (--lean-land) skips that part
    (bake/stage_clocks.py:65-79), which is why stage 1's planes = 216.6 s and stage 2's = 1189.2 s
    (runs/20261201-161712-release-land/run.json, runs/20261201-135125-release-world/run.json).
F2. `side_pieces.after_planes` in that clock is a lambda running BOTH side_pieces.after_planes AND cave_shell.in_bake
    (tools/world_bake.py:1247). In the live run (s1201k) the "side pieces:" line was flushed (log() flushes, bake/common.py:27-28)
    at 16:32:01 (step7.log mtime) and the process was still silent at 16:40 with no child process, 1 core busy:
    the tail is the cave shell (bake/cave_shell/step.py:80-145, a sequential loop over 602 frames).
F3. The brief's "03-land ~458 s" is not a stage time: 03-land took 7.2 s (run.json `snapshots[].seconds`). Stage 1 ([5], 533 s in
    s1201k, 535 s in s1201i) splits (step5.log of the keep 20261201-054908.F9zB; runs/20261201-161712-release-land/run.json):
    2 story trial passes (of --story-passes 3; the third is the real pass) and start-up, 16:15:00 -> 16:17:12 = 132 s (each: fit 6 s, solve 23 s, land 7 s, fine_field 26-30 s;
    step5.log:51,99); real pass solve 22.8 s, land 7.2 s, fine_field 123.3 s (surface 66 s at x5.3, step5.log:186-188),
    write 20 s, planes 216.6 s (planes_faces_stage 201.9 s x1.8: tiles 60 s x3.9 in 12 processes, join 84 s x1.0, room planes 19.7 s;
    step5.log:224-233 and the "clock planes_faces_stage" line). Single-core share of stage 1: about 380 of 533 s.
F4. Stage 2 ([7], 1335 s in s1201i): from-stage fine_field (snapshot of land): fine_field 107.6 s, write 20.4 s, planes 1189.2 s,
    of which planes_faces_stage ~200-263 s, paint 23-31 s, vertical_ways 7 s, cover 10 s, side pieces ~80 s (already in BAKE_JOBS
    processes, bake/side_frames.py:633), cave shell ~830 s on ONE core.
F5. Stage 2's resume of stage 1's stamp and surface MISSES every time: step7.log:5 `stamp: no state kept under 397237a93b1d;
    changed since 751c94b3edae: value solved` and step7.log:13 `surface: no state kept under 3511efb4eb5a; changed since
    4a44f387bf6a: value ridges`; the same two misses in release-keep/20261130-163128.lf4G/step7.log. FEAT.107's design reads them back;
    today stage 2 re-stamps (10.5 s) and re-solves the 283 surface tiles (surface_stage 76.8 s x5.5, step7.log:50). surface_resume
    keeps one entry (KEEP), so stage 1's parts.json is overwritten by stage 2's: the differing field cannot be read after the fact.
F6. Recent packages (storage/packages/*/land.log): release totals grew from ~1040-1330 s (Nov 8-11) to 2260-3838 s (Nov 28-Dec 1).
    Edges [4] is a steady 203-219 s (Godot, bake/steps/bake_edges.gd: "bake_edges: ... (187.3 s)", step4.log).
    Verify [10] 51-309 s (s1201i 51, s1129q 202, s1201b 268, s1201c 309).
F7. Incremental starts barely help today. s1201c: `reach: 0 rooms, 0 rects (settle 0 rooms)` (only project.godot changed), yet
    stage 1 702 s, stage 2 1561 s, release 2907 s. s1201b: reach 13 rooms -> 796 / 1596 / 3000 s. s1129p: 15 rooms -> 583 / 1409 /
    2441 s. The touched path replays only surface and planes tiles; read..fine_field's story passes, the planes join, paint, side
    pieces and the cave shell always run whole.
F8. Why s1201k (the Indemma rename) went full: its reach is `unbounded (code:facts, code:planes, code:world)` with only
    `found.json 10 rooms, arg:settle 0 rooms` bounded (release-keep/20261201-054908.F9zB/reach.json.part). The unbounded codes are all
    bake/paths.py (land.log "code:facts (bake/paths.py) ... code:world (bake/paths.py)"), whose diff (mume3d-landing, origin/main...HEAD)
    is docstrings plus new functions name_variants()/sibling_checkout() and OLD_NAMES: real syntax-tree changes, so the Python AST key
    did its job; the Godot-side reasons (project.godot config/name, fast_rooms.gd ENV const, comments in grid.gd, height_story.gd)
    only send the landing through the probe (tools/land.sh:486-493), they did not unbound the reach.
F9. Confirmed on the live s1201k stage 2 (step7.log:198-202): `clock after the planes stage: planes_faces_stage 178.1s x1.6,
    paint_after_planes 23.5s x4.5, vertical_ways 4.0s x1.0, cover_stage 10.2s x1.0, side_pieces.after_planes 910.6s x1.0`.
    side_pieces.bin written 16:32:01, cave_shell.bin written 16:45:40 (mume3d-landing/data/world mtimes): side pieces ~90 s,
    cave shell ~820 s (602 frames, 3849 rooms, 8 610 765 triangles, 1520 tiles, 37 MB; step7.log:199).
    The cave shell alone is ~36 % of the 2260 s release and ~61 % of stage 2.
F10. Cave shell profile (this session, read-only on inputs: `python3 bake-speed-profile/cs_frames.py OUT data/world/edges.json.gz MAP RES`
    from the main checkout, output to the scratchpad, cProfile on, one core, while s1201k ran; kept in
    `<storage>/after-rename/bake-speed-profile/` (csall.json per-frame times, csall.prof, csall.top.txt)):
    - 602 frames, 1123 s under cProfile (the in-bake run without profiler: ~820 s, so the profiler costs ~1.37x); peak RSS 673 MB.
    - Two frames are 61 % of it: space:goblin-town 357.7 s (269 shell rooms, 7 storeys, 48 secrets), space:moria 323.8 s (244 rooms,
      17 storeys, 62 secrets); then dol-guldur 77.2 s, the-troll-caves 41.5 s, the-trollshaws 25.3 s. The top 10 frames are 80 %;
      546 frames take under 1 s each (133 s together).
    - Frame-level parallelism alone is capped by goblin-town: an LPT schedule of the measured times gives 358 s on 4, 8 or 12 workers
      (~260 s without the profiler). The big frames must be split.
    - Where the time goes (cumulative): mesh.build 800 s; StoreyField.__call__ -> distance() 791.5 s (151 222 calls,
      bake/cave_shell/field.py:366); secrets.patches 638.8 s (bake/cave_shell/secrets.py:137: each hidden way builds a whole
      StoreyField and mesh.build for its window, and every point of it scans every room, link, rib and stub of the storey);
      storey_parts (the tiles' own mesh) 237.5 s; formations.plan 83 s; pack_tile + surface.at (vertex colours) 77 s.
    - Hot leaves (tottime): field.py:82 segment() 218 s / 28.9 M calls; noise.py:20 _mixed 117 s / 55.6 M calls; field.py:284
      blended 104 s; noise.py:28 value_noise 92.5 s / 13.9 M calls; field.py:76 rounded_rect 88 s / 11.4 M calls; field.py:274
      clearance 44 s; numpy clip wrappers ~65 s cumulative over 34.9 M calls. Small arrays, millions of numpy calls: Python and
      numpy call overhead, the textbook case for a C++ kernel.
    - Cross-frame state: none but rooms.sources() (lru_cache of the edge table and map, read-only) and the blob offsets `at`, which a
      parent can renumber; doors' `clear` is set per place (secrets before the doors' loop, step.py:98-110), so a split by secret must
      hand the `clear` values back and apply them in the same order.
F11. Godot side of s1201c: `stage 1 starts: full (stale from read: arg:settle; code:census (project.godot); code:edges (project.godot);
    ...)` and `reach: 0 rooms, 0 rects (settle 0 rooms)`: settle_input.json's bytes changed, no room's record did. Steps 2-4 always run in
    a release (bake/release.sh:262-268, recipe.py inputs), so a Godot code key matters for the landing decision (fresh / probe / bake,
    tools/land.sh:486-493) and for the stale reasons, not for the release's own steps 3-4.
F12. s1201k finished: `[7] done in 1291 s`, `[10] verify 56 s`, `every step ran in 2214 s` (packages/s1201k/land.log).

---------------------------------------------------------------------------------------------------------------------------------

## 1. Where a release's time goes (s1201i 2260 s / s1201k 2214 s, arch, NICE 0)

| Step / part | Seconds | Cores | Evidence |
|---|---|---|---|
| [2] facts, [3] settle+census | 6 + 20 | 1 | land.log |
| [4] edges (Godot bake_edges.gd) | 203-219 | 1 | step4.log `(187.3 s)` + Godot start |
| [5] stage 1: start-up + 2 story trial passes | 132 | 1 | F3 |
| [5] stage 1: solve, land | 30 | 1 | run.json |
| [5] stage 1: fine_field (stamp 26 s, surface 66 s) | 123 | 4.0 | step5.log:186-193 |
| [5] stage 1: write | 20 | 1 | run.json |
| [5] stage 1: planes (room planes 20, tiles 60 at x3.9, join 84, rest ~30) | 217 | 1.8 | F3 |
| [6] ledges | 22 | 1 | land.log |
| [7] stage 2: fine_field (resume MISSES: stamp + 283 surface tiles again) | 108 | 4.2 | F5 |
| [7] stage 2: write | 20 | 1 | run.json |
| [7] stage 2: planes_faces_stage | 178-263 | 1.6 | F9 |
| [7] stage 2: paint, vertical ways, cover | 38-48 | 1-4.5 | F9 |
| [7] stage 2: side pieces | ~90 | 12 procs (frames) | F9 |
| [7] stage 2: **cave shell** | **~820** | **1** | F9, F10 |
| [8]-[11] found land, manifest, verify, push | 20 + 6 + 51-309 + 28-36 | 1 | F6 |

Top 3 measured hotspots:
1. **Cave shell, ~820 s on one core** (36 % of the release). Inside it: StoreyField.distance() 70 %, of which the hidden ways' patches
   (secrets.patches) 57 % of the step; two frames (goblin-town, moria) 61 %.
2. **The single-core Python of stage 1 and the planes stage**: story passes 132 s, planes join 84 s (mouth_land 26 s, decks 14 s,
   valleys 7.6 s, side_land 8 s), room planes 20 s, solve 23 s per pass (4 a release).
3. **Edges, ~205 s of Godot on one thread**, every release (and inside every probe); plus stage 2's resume that misses every time
   (~90 s of stamp and surface solved twice).

And the structural one (point 1): every recent landing is a whole bake. Even `reach: 0 rooms` (s1201c) cost 2907 s, because the
touched path only replays surface and planes tiles, and a single shared module (bake/paths.py) unbounds the reach.

## 2. The slices

Order letters: A = parallel (point 2), B = incremental (point 1), C = C++ (point 3), D = Godot content keys (point 4).
Each slice is one branch, one ticket section, gated, landed through a package; numbers are arch with nothing else baking.

### A1. Cave shell frames in a worker pool (point 2) — first
- Change: bake/cave_shell/step.py run(): build each frame's (row, [raw blocks]) in a worker (a function of the frame name alone),
  largest first (by the previous bake's per-frame seconds, or by the frame's shell room count), then the parent concatenates in the
  frame order of wave_frames() and renumbers `at`. zones' `standing` merged in that same order. Run it in a fresh process
  (python3 -m bake.cave_shell.step, as paint_stage runs, tools/world_bake.py:1262-1270) so the pool forks from ~700 MB, not from the
  2.9 GB world_bake process (its refcounts would dirty the inherited pages).
- Workers: bake/ctx.machine_jobs() (BAKE_JOBS), capped by a memory budget: workers = min(BAKE_JOBS, floor(free GB / 1.0)).
- Gain: 820 s -> ~260 s (bounded by goblin-town, F10 LPT). Alone it is not enough; A2 removes the cap.
- Risk: bytes: the blob order and `at` are the only cross-frame coupling; zstd output is a function of the raw bytes and LEVEL.
  Memory: 12 x ~0.7 GB peak (673 MB measured for the one process) ~8 GB worst case; with A2's finer tasks the same.
- Proof: cave_shell.bin and play_zones_cave.json sha256 equal to the serial run's, with BAKE_JOBS=1 and =12 (a unit test on a
  handful of frames; one full run compared byte for byte).

### A2. Split the big frames: by storey and by hidden way (point 2)
- Change: the unit of work becomes (frame, storey) for storey_parts + formations + fields, and (frame, storey, secret) for
  secrets.patches (each patch already builds its own StoreyField, secrets.py:122-134, so it is independent but for doors'
  `clear`, which the worker returns and the parent applies in place.secrets order before the doors' loop, step.py:98-110).
  ways.seat_ups (step.py:74) mutates the place per storey before anything is cut: run it in the parent (cheap) or per storey first.
- Gain: tasks of goblin-town become ~55 (7 storeys + 48 secrets), moria ~79. The makespan falls towards total/12: ~820/12 = 70 s
  plus imbalance, estimate **~100 s**.
- Risk: the order of mutations on `place` (doors' clear, seat_ups); a test that runs one heavy frame serial and split and compares
  the header JSON and blobs.

### C1. StoreyField.distance() in C++ (point 3)
- Change: a kernel bake/cave_shell_kernels.cpp (via bake/native.py's library(), parity flags, the same pattern as
  surface_kernels.cpp) for the field at a batch of points: segment, rounded_rect, smin, stub, way, value_noise/_mixed (bake/noise.py),
  blended, clearance, bent, room_shape, vast; the Python loop kept as the reference (MUME_BAKE_NATIVE=off) and a parity test per
  function on random points. Exact op order of the numpy expressions (no FMA, no fast-math: native_cache.PARITY_FLAGS), np.hypot =
  libm hypot, np.clip = min/max in the same order.
- Gain: distance() is 70 % of the step; the leaves are numpy call overhead on small arrays (28.9 M segment calls at 7.5 us each), so
  10-30x on that part is typical. Cave shell CPU 820 s -> ~250-300 s serial, **~30-40 s** with A1+A2.
- Risk: bit-exactness of transcendental functions (hypot, exp, sin in surface.shades) between numpy and C: numpy calls the platform
  libm for these on float64, so the same libm gives the same bits; any numpy SIMD loop (AVX512 exp/sin in numpy >= 1.22 for float32
  and some float64 paths) is NOT libm: the parity test must cover every function on many values, and a function that differs stays in
  numpy. Keep value_noise's uint32 integer hash exact.
- Not chosen: culling far rooms per point/window in Python. It is the larger algorithmic win, but smin(a, b, k) at h = 1 returns
  b + (a - b), which is not always bit-equal to a, so dropping far elements may move bits: it would be a deliberate, user-accepted
  world change, not part of a byte-identical slice. Record it as a follow-up.

### B1. The cave shell kept per frame (point 1)
- Change: each frame's (row, blocks) cached under a key of what the frame reads: its edge-table frame entry and rooms (rooms.load
  reads the edge table, the map, data/cave_shell_pilot.json, data/cave_shell_waves.json, the frame_land data), the code key of
  bake.cave_shell + bake.noise + bake.frame_land + bake.face_line (manifest.code_key over the package), the Python/numpy versions; via
  bake/surface_resume.key_parts (the same machinery as the stamp and the mountain field) in the keep folder. A miss names the parts.
- Gain: a typical landing touches few or no caves: ~820 s -> seconds. A full bake: none.
- Risk: a key missing an input gives a stale frame. Guard: tests/test_cave_shell_*: the key changes when each input changes; and once
  per release-type check, `--cave-check` runs everything and compares (as story_cache's --story-check does).

### B2. An empty reach bakes nothing (point 1)
- Change: bake/release.sh after step 4: when stale.py reach is bounded and empty (`rooms: [], rects: []`, no unbounded part, the
  touched area of every changed input zero) and no code/knob of the bake changed, copy nothing, skip [5]-[7], and write the manifest
  again with the new input sums (the outputs are the kept ones). s1201c is the case: `reach: 0 rooms, 0 rects (settle 0 rooms)`.
- Gain: s1201c-type landings 2907 s -> ~250 s (steps 2-4 + manifest + verify).
- Risk: reach.py's per-room diff missing a field the bake reads. Proof before enabling: for the last 5 packages whose reach was bounded,
  rerun the stale check on their trees and, for one empty-reach case, bake fully and compare the world byte for byte with the kept one.

### B3. bake/paths.py out of the code keys (point 1)
- Change: bake.paths finds files and settings; what it finds is already in the input sums (every input's sha256) and the knobs
  (BAKE_WORKERS/BAKE_JOBS change no byte by contract). Add it to a LOCATION list beside manifest.NO_BYTES (bake/manifest.py:144),
  with a guard test: no baked value flows from bake.paths but paths and settings (an AST check: its functions return paths/strings
  and machine settings only; no numeric constant of it is read by a bake module).
- Gain: s1201k's whole bake would have been bounded (found.json 10 rooms): with B1/B4 a ~600-900 s landing instead of 2214 s.
- Risk: a real behaviour change in paths.py (another file found) is caught by the input sums only if that file is a declared input;
  an undeclared read is the existing hole either way (manifest INPUTS). The general fix is B5.

### B4. Stage 2 resume that hits (point 1)
- Change: find why stage 2's stamp key misses on `value solved` and the surface key on `value ridges` (F5): set surface_resume
  KEEP=2 for one trial, keep both parts.json, diff the parts and then the two values (dump both canonical() forms). Likely a value
  stage 1's real pass adds to `solved` or the ridges after the story passes that stage 2's restart from the land snapshot recomputes
  differently (order, a set iteration, or a field the snapshot does not carry).
- Gain: ~90 s each release (stamp 10.5 s, surface 76.8 s at x5.5, constraints 5.7 s), more on a loaded machine.
- Risk: if the values truly differ, the stage-2 world differs from a stage-1-resumed one: the fix must keep the shipped bytes (the
  stage-2 full computation is today's truth; the resume must reproduce it).

### B5. Stage-level early cutoff and function-level code keys (point 1, later)
- Change: (a) when a stage reruns, hash its snapshot outputs (runs/*/NN-stage/height.npz, ctx.pkl's content) and compare with the
  kept run; equal outputs + unchanged downstream code = link the kept downstream snapshots (snapshots.py already links read..land for
  stage 2). (b) Key each stage by the code it really runs: bake/story_cache.py already records the files a pass runs with
  sys.monitoring PY_START (its docstring, lines 14-19); extend that to code objects (each function's syntax tree) per stage, so an
  added or edited function nobody calls changes no key. bake/code_stages.py's static walk stays the fallback.
- Gain: renames and refactors stop forcing whole bakes; typical code-touching landings get the incremental path.
- Risk: dynamic reach misses code that runs only on other inputs (a branch not taken this time): the key must hold every function of
  a module that ran, not only the lines; a CI test that a recorded stage key changes when any function of a touched module changes.

### B6. After-planes passes incremental (point 1, later)
- side pieces (~90 s, already per frame in BAKE_JOBS) and paint/cover keyed per frame or tile like B1; stage 1's story passes cached
  per input subset (story_cache misses on any read..fine_field input today). Each ~20-90 s on a typical landing.

### A3. Edges in threads or out of Godot (point 2/3)
- bake_edges.gd: 187 s single-threaded GDScript, every release and every probe. First profile it (Godot --profile or Prof zones,
  src/shared/core/prof.gd); then either WorkerThreadPool over rooms (order of the output kept by sorting) or the hot part in the native
  extension already shipped (native/, BandBodies). Gain up to ~150 s per release and per probe. Not measured yet: a worker's first task.

### A4. Verify checks side by side
- bake/verify.py: ~25 independent verify_* functions (verify.py:256-800); 51-309 s (the long ones on loaded days). A process pool over
  checks, output in the fixed order. Gain 30-200 s. Low risk (verify writes nothing but verified.json).

### C2. Other C++ candidates (point 3, after a profile of each)
- The planes join (84 s x1.0: mouth_land 26 s, decks_stage 14 s, valleys 7.6 s, side_land.apply 8 s), room planes' CG (12.4 s),
  stage-1 story passes' mountain.cached_build (12-16 s per pass, 4 per release, a cache miss each pass: step5.log:45,93,146).
  Profile with cProfile on a stage-bisect run from snapshots (python3 bake/stage_bisect.py / --from-stage planes on a scratch out)
  before choosing; only number-crunching loops go to C++.

### D1. Godot code keyed by content (point 4)
- Change: bake/manifest.py `_code_sha` (line 601) for a .gd file: the sha of `_gd_strip(text, strings=True)` (line 370: comments,
  `##` doc comments included, removed; strings kept) with trailing whitespace and blank lines dropped; project_bytes() (line 568)
  also drops the [application] keys no headless step reads: config/name, config/description, config/icon, boot_splash/*,
  run/main_scene* (a list with a test that bake/steps/*.gd and their reach never call ProjectSettings for them). Old manifests'
  sums stay valid by a VERSION bump that re-keys once (one probe after landing).
- Gain: comment/name-only Godot edits stop asking the probe (~250 s: steps 3, 4, 6) or a bake; s1201c's project.godot reason
  disappears where only config/name changed. In s1201k the Godot changes included a real const (fast_rooms.gd ENV): the probe still
  decides those, correctly.
- Risk: a string or setting that does change Godot's output stripped by mistake: strings are kept; only listed project keys dropped.

## 3. Recommended order

1. **A1 + A2** (one branch: cave shell in a pool, split by storey and secret): the largest, safest, measurable win (~720 s every
   release). Byte proof is a file compare of cave_shell.bin.
2. **B4** (stage-2 resume hit): a bug against FEAT.107, ~90 s, small.
3. **B2 + B3** (empty reach bakes nothing; paths.py out of the code keys): small code, removes the s1201c and s1201k full bakes.
4. **B1** (cave shell per-frame keep): turns the remaining cave shell cost into seconds on typical landings.
5. **D1** (Godot content keys): small, saves probes.
6. **C1** (distance() in C++): after A2, the cave shell is ~100 s; C1 takes it to ~30-40 s and halves CPU (useful while captures run).
7. **A3, A4, C2, B5, B6** as measured follow-ups.

## 4. Expected gains (estimates on s1201i's 2260 s; the measured basis is in section 1)

| After | Full release | Typical landing (bounded reach) |
|---|---|---|
| now | 2260 s | 2400-3000 s (s1129p 2441, s1201b 3000; loaded machine) |
| A1+A2 | ~1540 s | ~1700-2300 s |
| + B4 | ~1450 s | ~1600-2200 s |
| + B2+B3 | same | rename-type and empty-reach landings ~250-900 s |
| + B1 | same | ~800-1000 s (cave shell replayed) |
| + C1 | ~1390 s | same |
| + A3 (edges) + A4 (verify) | ~1200 s | ~650-850 s |
| + C2 / B5 / B6 | ~900-1000 s | ~500-600 s |

Package total (~54 min) -> ~30 min for a typical landing after A1, A2, B1-B4.

## 5. Memory and machine rules
- arch has 30 GB; a capture Godot ~7 GB, a full-map Godot 3.5-5.6 GB (GODOT_SLOT_GB=8). A bake's worker pools must leave 8 GB:
  every new pool takes min(BAKE_JOBS, budget) with budget from MemAvailable minus GODOT_SLOT_GB, per worker the measured peak
  (cave shell ~0.7 GB; planes tiles' processes as today).
- Pools fork from a small process (the cave shell in its own subprocess), and gc.freeze() before forking where the parent is large
  (tools/planes_faces_stage.py:510-513 does this).
- Never parallel captures; no bake during a capture; one release bake at a time (bake.lock).

## 6. How each slice proves the world is byte-identical
- Baseline: one release-style trial on main (`bake/release.sh --run --no-push --out DIR_MAIN`), kept; each slice's trial on the same
  tree + slice (`--out DIR_SLICE`); `python3 bake/compare.py DIR_MAIN DIR_SLICE` must say EQUAL for every file (or the manifests'
  `outputs` sha256 compared, bake/manifest.py write()). For the cave shell alone, `python3 -m bake.cave_shell.step --out D
  --edges E --map M` serial vs pooled, cmp of cave_shell.bin and play_zones_cave.json.
- Parallel slices: BAKE_JOBS=1 vs 12 equal.
- Incremental slices (B1, B2, B4, B5): the incremental result equals a full bake of the same tree (`--full`).
- Kernels (C1, C2): a parity unit test per function on random and edge-case inputs (MUME_BAKE_NATIVE=off vs on), as
  story_sweeps/mountain/surface kernels have.

## 7. What a worker needs to start (A1+A2)
- Branch off main after RENAME DONE (the paths say mume3d; after the rename they will say indemma).
- Files: bake/cave_shell/step.py (run, storey_parts), bake/cave_shell/secrets.py (patches, field_of), bake/cave_shell/ways.py
  (seat_ups), bake/ctx.py (machine_jobs, _pool), tools/world_bake.py:1247 (the after-planes lambda: cave_shell.in_bake),
  bake/code_stages.py RUN_BY_PATH (a step run as a subprocess must be listed there, as paint_stage is).
- The baseline command: `python3 -m bake.cave_shell.step --out SCRATCH --edges data/world/edges.json.gz --map MAP` (~14 min serial),
  its cave_shell.bin kept as the reference; per-frame times: `<storage>/after-rename/bake-speed-profile/cs_frames.py`.
- Heaviest frames for quick tests: space:goblin-town (358 s profiled), space:moria (324 s), space:dol-guldur (77 s); a quick test on
  space:the-old-orc-caves (9 s) and space:dark-cave (5 s).
- Rules: workers never bake; trials through the coordinator; Godot slots and memory as above.

## 8. Open questions for the adviser
1. C1's byte parity of numpy's float64 transcendental loops against libm on arch (numpy 2.x with SIMD dispatch): is a per-function
   parity test enough, or should the kernel call numpy-equivalent routines?
2. B3: is "a location module out of the code key" acceptable, or go straight to B5's recorded function-level keys?
3. A2: per-secret tasks rebuild a StoreyField each (as today); is it worth sharing the storey field between them instead (less CPU, more
   coupling)?
4. Whether to accept a one-time world change for window culling in StoreyField (much bigger cave-shell win than C1) — a user call.
