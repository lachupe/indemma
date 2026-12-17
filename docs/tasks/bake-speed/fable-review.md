# Fable review of the bake speed plan (PERF draft "p-bake-speed")

2026-12-01, adviser, read-only. Reviewed: `bake-speed-plan.md`, `PERF.p-bake-speed.md`, `bake-speed-profile/`, and the code in
`mume3d` at aed458f61 (bake/cave_shell/*, bake/noise.py, bake/native.py, bake/native_cache.py, bake/ctx.py, bake/manifest.py,
bake/surface_resume.py, bake/code_stages.py, bake/paths.py, bake/side_frames.py, tools/world_bake.py) and the logs the plan cites.
Nothing heavy was run; two numeric probes of a second each (numpy against the C library) are the only measurements of my own.

**Verdict: the diagnosis is right and the plan is sound, but the order should change.** The cave shell is the hotspot, and about
40 % of its time is repeated work that plain Python can remove with no byte moved. That goes first, before the pool. The C++
kernel for the cave shell (C1) should be dropped from the first rounds: on arch numpy's `**` and `exp` are not the C library's,
and `out ** 4` sits in the hottest path.

## 1. Is the diagnosis right?

Checked and confirmed:

| Claim | Check |
|---|---|
| F2/F9: the 910 s "side_pieces.after_planes" clock holds side pieces and the cave shell | `tools/world_bake.py:1247`: one lambda runs both. `step7.log:198-202` of keep 20261201-054908.F9zB reads as quoted |
| F5: stage 2's resume misses every time | `step7.log:5,11,12`: stamp misses on `value solved`, surface and constraints on `value ridges`; line 165 misses again on `value sockets` |
| F7: s1201c, reach 0 rooms, still 702 s + 1561 s | `packages/s1201c/land.log:36-48` |
| F10: 602 frames, 1123 s profiled, 673 MB, two frames 61 %, top ten 80 %, 546 frames under 1 s | recomputed from `csall.json`: the same numbers |
| F10 hot leaves | `csall.top.txt`: as quoted |
| The cave shell is one sequential loop with `at` and `doors` as the only cross-frame state | `bake/cave_shell/step.py:80-145`; `rooms.py:354` is the only cache |
| Code keys are syntax trees without docstrings; NO_BYTES at manifest.py:144 | `bake/manifest.py:315-330,144` |

Corrections:

1. **"12 cores" is 6 cores with 12 threads** (Ryzen 5 9600X). Twelve number-crunching processes give about 7 to 8 times one core,
   not 12. A2's "820/12 = 70 s, estimate ~100 s" is optimistic: expect 110-150 s from A1+A2 alone. The same holds for every
   "x12" in the gains table.
2. **C1's parity premise is wrong on this machine.** The plan says numpy calls the C library for float64 `hypot`, `exp`, `sin`.
   Measured on arch (numpy 2.5.5, glibc 2.44, AVX-512 on), one million values each, numpy against `libm.so.6`:
   - `hypot`, `sin`, `cos`: 0 differ.
   - `exp`: 4.6 % differ. `x ** 4`, `** 0.6`, `** 2.5`, `** 3` (numpy's power loop): 5.3 % differ. `arctan2`: 7.8 % differ.
   - `x ** 4` against `(x*x)*(x*x)`: 50 % differ.
   `field.py:290` (`w = 1.0 / (out ** 4 + 1.0)` in `blended()`) runs in every `distance()` call through `bent()`; `field.py:298`
   uses `exp`. A C++ kernel cannot reproduce these bits with the C library.
3. **The plan missed that much of the cave shell's time is redundant**, removable in Python with identical bytes (section 3, C0):
   - `room_shape()` (field.py:311) computes three scalar `value_noise` calls per room on every call; they depend on the room and
     the seed only. That is about 11.8 M of the 13.9 M `value_noise` calls (243 s cumulative, profiled).
   - `vast()` (field.py:332) computes `clearance` and four noise fields before it looks whether any room has a `reach`; where none
     has, it returns None. 117 s cumulative.
   - `clearance()` runs twice per `distance()` on the same points (in `bent()` and in `vast()`): 346 140 calls for 151 222.
   - A patch's `__call__` (field.py:353) calls `distance()` twice, without and with the cut. The two are the same up to the stubs'
     loop (bent, members, links, blocks, voids, vast, stubs); they differ only from "for r in cuts". The patches are 639 s of 1123.
4. The profile ran under cProfile while s1201k baked. The proportions hold; the leaf times of tiny functions are overstated, so
   every gain estimate from it is an estimate, not a measurement.
5. **The ticket's "typical landing at most 900 s" is not reached by the first slices.** Per F7, read to fine_field, the story
   passes, the planes join, paint and side pieces always run whole; after A1, A2, B1-B4 a bounded landing is nearer 1100-1200 s
   than the table's 800-1000 s. The target needs A3 (edges) and B5a/B6 as well. Say so in the ticket.

## 2. The four open questions

**Q1. Is a per-function parity test enough for C1, or should the kernel call numpy-equivalent routines?**
Neither is enough as written. The test would correctly fail for `pow` and `exp` today, and it can pass today for `sin`/`hypot`
and fail after the next numpy upgrade moves them to a vector loop. If C1 is ever built: the kernel may use only + - * /, sqrt,
fabs, floor, min/max written as numpy's own select, the integer hash, and `hypot`/`sin`/`cos` behind a start-up self-check;
`blended()` (the `** 4` and the `exp`) stays in numpy and its result is passed in. That leaves `blended` (104 s own time) outside
the kernel and shrinks C1's gain. My advice is not to build C1 now (section 3).

**Q2. B3: a location module out of the code key, or straight to B5's recorded function keys?**
Neither as written. `bake/paths.py` is not only locations: it holds `read_json`/`write_json` (line 224-235: the bytes of written
JSON), `PANDORA_FILE` and `current_map()` (which input is read), `stamped()`/`differs()`. Split it first: a pure location and
machine-settings module, out of the key with the plan's guard test, and a small keyed module for what shapes bytes. Do not build
B5b (keys from `sys.monitoring`): a key recorded from one run misses the branch not taken that time, and a stale world from it
is found late. If function-level keys are wanted later, make them static: the functions a stage's graph names, transitively.
Note also that s1201k would have gone full under any scheme if a kept function now calls the new ones; B3's gain is rare.

**Q3. A2: share the storey field between the per-secret tasks?**
No sharing across tasks. Share inside one patch instead: compute the common part of the two `distance()` calls once (correction
3). That takes most of the saving with no coupling between tasks. Each secret task rebuilds the storey's main field (a cheap
constructor) and is handed the storey's `aprons`.

**Q4. A one-time world change for window culling?**
Do not ask the user for it now. First do the culling that moves no byte: a term joined by `np.minimum`/`np.maximum` (clearance
lines, ribs, guarded lines, built rooms) can be skipped exactly when its bound over the batch cannot win; only the `smin` terms
(links, stubs, vast) cannot. After C0, the pool and the per-frame keep, a full cave shell is about a minute and a typical landing
replays it; the inexact culling would buy seconds for a changed world. Keep it as a recorded follow-up.

## 3. Slice order

Changed order, by gain per risk:

0. **H0, the identity harness** (new, half a day; section 5). Without it every later slice proves its bytes by a 37-minute bake.
1. **C0, exact Python savings in `field.py`** (new): room constants made once per field; `vast()` returns early; one `clearance`
   per `distance()`; a patch's common part computed once. No concurrency, no memory change, about 30 lines. Estimate from the
   profile: 35-45 % of the cave shell, 820 s to about 450-500 s on one core. Proof: `cave_shell.bin` byte for byte.
2. **A1 + A2, the pool** (as planned, with the fixes of section 4). Estimate after C0: 70-100 s.
3. **B4** (the resume miss) and **D1** (Godot content keys): small, independent, can go to a second worker beside 1-2.
4. **A3's profile and A4** moved up from "follow-ups". After step 2 the edge bake (205 s, one thread, every release and every
   probe) is the largest single item left, larger than B4's 90 s; A4 (verify side by side, 30-200 s) is low risk.
5. **B1**, keyed as section 5 says, then **B2**, then **B3** after the split of `paths.py`.
6. **The C++ point, retargeted**: profile the planes join (84 s on one core, in both stages), the story passes (132 s) and the
   edge bake, and put the kernel where a real loop is left (C2, A3). C1 only if a measurement after steps 1-2 still shows the
   cave shell above about 2 minutes.

Why the pool is not first: C0 is smaller, cannot break order or memory, and lowers the size of the largest task that caps the
pool. Why C1 falls: the highest byte risk of the plan (correction 2) for at most a minute on full bakes once B1 exists.

Tell the user plainly that this moves "hot loops to C++" away from the cave shell to the planes join and the edges, and why.

## 4. Determinism: one concrete rule each

**Pool ordering.**
- Workers return `(index, row parts, [raw, packed blocks])`; the parent alone assigns `at`, in the order of `wave_frames()`,
  then storey, then secrets, tiles, formations, fields as `step.py:92-136` does today. Nothing is ordered by completion.
- Do not use `ctx.pmap`: it cuts the list into contiguous chunks (ctx.py:91), which defeats largest-first. Use the fork pool
  with `imap_unordered` and chunk size 1, results placed by index.
- **`seat_ups` is a cross-storey coupling the plan understates.** `ways.py:101-104` moves the way down of a room on another
  storey when it seats a way up; `shaft_boxes()` of that storey reads it. Today a storey sees the seats of the storeys looped
  before it and not of those after. The parent must loop the storeys in today's order, run `seat_ups` there (it needs only a few
  field reads), and hand each storey task a copy of `way_spots` as it stood at that moment. "Per storey first" in a worker, or
  all seats before all storeys, can move bytes.
- Doors: the storey task computes `clear` for every door of its storey; a secret task returns its own; the parent takes the
  secret's where there is one, else the storey's. That equals today's `setdefault` then `"clear" not in door`.
- Two phases per frame: storeys first (they produce `aprons`), then that frame's secrets.
- Fork, not spawn, so workers share the parent's string hash seed; and the harness runs the serial reference under two values
  of `PYTHONHASHSEED`, since the step moves into a fresh process.

**Parallel float sums.**
- In the pool no float crosses a task boundary except by pickle, which is exact; the counters summed in the parent are integers.
- Split work only where today's code already has separate arrays (frame, storey, secret). Never split an array that feeds a
  reduction (`sum`, `mean`, `norm`, `cumsum`): numpy's pairwise sum depends on the array's length.
- In a threaded kernel, one thread computes each output element whole, with the inner loop in the reference's order; no
  reduction across threads. Where one is ever needed: fixed blocks of a constant size, reduced in block order, whatever the
  thread count.
- Keep `OMP_NUM_THREADS=1` (world_bake.py:61 sets it) in the new subprocess, and add `OPENBLAS_NUM_THREADS=1`.

**C++ against numpy.**
- The allowed operations of Q1 only; `pow`, `exp`, `arctan2` never in a kernel (measured above).
- `np.maximum`, `np.minimum`, `np.clip` written as numpy's own select, and tested on +0.0, -0.0 and equal operands: the
  vector loop and `std::max`/`fmax` need not agree on the sign of zero.
- The parity test replays recorded calls from one real storey (goblin-town), not only random points, and compares bits.
- A start-up self-check (a few thousand fixed values of `hypot`, `sin`, `cos` against numpy) that falls back to the Python
  loop with a logged reason, as `native.py` does for a failed build.
- The end proof stays the file: `cave_shell.bin` equal with `MUME_BAKE_NATIVE` on and off.

## 5. What is missing, and what to drop

**Missing.**
1. **The identity harness (H0).** The cave shell step writes a sidecar of digests: per frame, storey, secret and tile, the
   sha256 of the raw (unpacked) block and of the row. A reference set is kept in `storage/` for all 602 frames. A slice then
   tests goblin-town, moria and three small frames in minutes and names the first block that differs; comparing raw blocks
   tells a geometry change from a zstd change. Matrix: `BAKE_JOBS` 1 and 12, native on and off, two hash seeds.
2. **A toolchain stamp.** The world's bytes depend on numpy's version and its CPU dispatch (AVX-512 here), glibc, zstd and the
   compiler. `surface_resume` keys hold the Python and numpy versions only. Put the stamp (python, numpy, numpy's CPU features,
   glibc, zstd, compiler) in the manifest and in every cache key, and have `compare.py` say when two bakes differ in it. An
   Arch system upgrade between a baseline and a slice otherwise gives a false red, or hides a real one. The laptop's entries
   must never be read on arch.
3. **B1's key should be the loaded place, not a list of files.** Key each frame by the sha256 of `canonical(place)` after
   `rooms.load()` (65 s for all 602 frames under the profiler), plus the pilot's row, the code key of the import graph of
   `bake.cave_shell.step` (from `manifest.code_key`, not a hand list), and the stamp. A hand list of inputs is the hole the plan
   names as its own risk; anything the step reads outside the place (a data file read by `frame_land` or `formations`) must be
   listed and guarded by a test.
4. **Caching across packages.** Each package gets a new keep folder, so a per-frame keep there helps only stage 2 of the same
   release. Put it in one content-addressed folder under `storage/` shared by packages and trials, written atomically, pruned
   by age and size, with a `--cave-check` on a few frames in every release.
5. **Memory against captures.** The parent `world_bake` (2.9 GB) stays alive while the cave shell subprocess runs: 2.9 +
   12 x 0.7 is about 11.3 GB, just under the ticket's 12 GB. A budget read from `MemAvailable` at pool start does not see a
   capture that starts a minute later. Take the worker count from `machine.conf` (a new key or `BAKE_JOBS`), use `MemAvailable`
   only to lower it, and measure whether 12 workers beat 6-8 by enough on 6 cores to be worth the memory.
6. **Timing on a shared machine.** Other sessions' gates and Godots share the 6 cores. Before/after numbers need a quiet
   machine, or CPU seconds beside wall seconds.
7. **B2's record.** A release that copies the kept world must say so in its manifest (which kept bake the outputs came from),
   and D1 should land before B2: it removes most of the cases B2 exists for.

**Drop or defer.**
- C1 from the first rounds (section 3).
- B5b, keys recorded with `sys.monitoring` (Q2). B5a (equal stage outputs let the later stages be reused) stays; it is the
  sound form.
- Window culling as a world change (Q4).
- B3 as written; it returns after `paths.py` is split.

## 6. Recommendation for the user

The plan found the right problem: the cave shell runs about 820 s on one core, 36 % of a release, and the numbers hold against
the logs and the code. Start with two things the plan lacks: a small byte-identity harness, then about 30 lines of Python in
the cave field that stop it computing the same things twice (an estimated 35-45 % off, no byte changed). Then the pool; arch
has 6 cores with 12 threads, so expect the cave shell at 70-100 s, not 30. Fix the stage-2 resume and the Godot content keys
beside it, then keep the cave shell per frame so that a typical landing skips it. The C++ kernel for the cave shell should
wait: on arch numpy's power and exp differ from the C library in about 5 % of values, so it cannot keep the world identical
as planned; C++ is better spent on the planes join and the edge bake after a profile. Expected: a full release from about
37 minutes to about 24-25 after the first three steps. The ticket's 15-minute target for a typical landing also needs the
edge bake and the later incremental slices, and the ticket should say so.
