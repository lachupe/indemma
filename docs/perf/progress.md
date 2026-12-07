# Performance work: progress

The one page for where performance stands, every load test, and every change. Raw rows: [tour-results.md](tour-results.md).
How the tour works: PERF.1. The programme and its findings: PERF.34. Last updated 2026-11-24.

## 1. Where we stand

**Latest tour on each machine.** Road route, in a window, each machine's own settings, commit 9d6cb4ccf (2026-11-21, just
after the new model set, PERF.35).

| Machine | Settings | Walk fps | Stay fps | Worst frame | Compared with the road baseline before PERF.35 |
|---|---|---|---|---|---|
| arch (RTX 3060 Ti) | full, Forward+ | 24.0 | 114.9 | 611 ms | walk 26.1-26.5, stay 117.7-122.4, worst 459-461: **slower** |
| ThinkPad (Intel iGPU) | laptop, Mobile, scale 0.7 | 10.7 | 25.3 | 610 ms | walk 11.2-11.6, stay 31.1-34.5, worst 512-579: **slower** |

Read these with care:

- **They are three days old.** Main has 469 more commits (not counting merges) since 9d6cb4ccf and no tour has run on any of them.
- **Each is one kept run.** The ThinkPad's also had 921 MB in swap, and its rows are only on the unlanded branch
  `perf/perf35-tours`, not yet in tour-results.md.
- **arch's stay fps flatters it.** The total is pulled up by the easy Trollshaws road (278 fps standing). Standing on the
  Bree road it is 31 fps, and in Crack-Mirkwood 35.

**The main bottleneck now.**

- **arch: the main thread building rooms while you walk.** In the latest run, slow frames (over 50 ms) were mostly owned by
  `room.dressing` (23.9 s), then `map_filler` (6.4 s) and `side_draw` (5.1 s). The GPU is not the limit on the walk.
  PERF.36's headless profile puts about half of the dressing in the woods.
- **ThinkPad: drawing and room building together.** Slow frames: `draw` 51.6 s, `room.dressing` 30.1 s. Worst place:
  Crack-Mirkwood, where the GPU takes 57.9 ms a frame, up from 34.8 before PERF.35 with only 7 % more triangles. The cause
  is not yet looked at (textures, leaf cut-outs and overdraw are the suspects in the ticket).

**What is next.** Finish PERF.36 (section 5), then a window tour on both machines. Separately, find why the light models
cost the ThinkPad so much in Mirkwood.

## 2. Load tests

One row per session; repeated runs are grouped. All numbers are the tour's `total` row. **Walk, stay and worst show the
range of the kept runs**; a run is dropped only where PERF.1 or PERF.35 records why. The file holds 11 sessions, 37 runs
and 190 rows, all listed here; the twelfth session (perf35-laptop) is on a branch and marked. The 2026-12-05 sessions (PERF.50) are in tour-results.md and not here; 2026-12-07's are sets k-n.

**Compare only rows with the same Set letter.** A different letter means a different route, renderer, display, preset,
machine or cache state, so the difference between them is not a gain or a loss. Sets c/g and d/f are deliberate renderer
tests of the same code. Sets h and j differ only in render scale (0.67 and 0.7). The old route (`old 5`: Blue Mountains,
Shire, east of Bree, Mirkwood, Fangorn, one step a second) and the road route (`roads 3`: Bree to Last Bridge, Trollshaws
to Brolg, Crack to Mirkwood, a step every 250 ms) can never be compared.

| Set | Date | Commit | Label | Machine | Preset | Renderer, display | Route | Caches | Runs (kept) | Walk fps | Stay fps | Worst frame ms | Note |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| a | 2026-11-21 | 29624ab79 | PERF.1-baseline | arch | full | Mobile, off screen | old 5 | cold | 1 (1) | 22.4 | 30.3 | 1265 | First tour. Pipeline counter not yet fixed on this row. |
| b | 2026-11-21 | fc55e2712 | PERF.1-baseline | ThinkPad | laptop | Mobile, off screen | old 5 | cold | 1 (1) | 41.8 | 48.4 | 1380 | First tour; 613 MB in swap. |
| c | 2026-11-21 | eef20ab33 | baseline-arch-1..4 | arch | full | Mobile, off screen | old 5 | warm | 4 (3) | 32.3-32.5 | 36.2-36.4 | 448-462 | Run 1 dropped: first tour after a bake. arch never plays Mobile. |
| d | 2026-11-21 | f5aabb649 | baseline-laptop-1..4 | ThinkPad | laptop | Mobile, off screen | old 5 | warm | 4 (3) | 88.6-93.5 | 138.8-142.0 | 169-176 | Run 1 dropped: 1.2 GB swap from before the run. |
| e | 2026-11-21 | f6aaa2131 | baseline-laptop-full-1..4 | ThinkPad | full | Mobile, off screen | old 5 | run 1 cold, rest warm | 4 (3) | 35.9-42.4 | 59.3-61.0 | 596-615 | Run 1 (cold) dropped. Walk spread 17 %: CPU clock. |
| f | 2026-11-21 | 67c0ef7a4 | laptop-fp-1..3 | ThinkPad | laptop | Forward+, off screen | old 5 | warm | 3 (2) | 45.9-46.2 | 52.6-52.7 | 530-593 | Run 1 dropped (shader compile). Renderer test against set d. |
| g | 2026-11-21 | eef20ab33 | baseline-arch-fp-1..4 | arch | full | Forward+, off screen | old 5 | warm | 4 (3) | 33.8-34.3 | 37.1-37.7 | 450-457 | Run 1 dropped. Same code as set c, the renderer arch plays. |
| h | 2026-11-21 | 714ab5b52 | roads-laptop-1..6 | ThinkPad | laptop | Mobile, window, scale 0.67 | roads 3 | warm | 6 (4) | 10.8-11.3 | 32.7-34.0 | 506-4341 | Runs 1-2 dropped. Run 5 has one 4.3 s frame. |
| i | 2026-11-21 | a93c390da | roads-arch-1..4 | arch | full | Forward+, window | roads 3 | warm | 4 (3) | 26.1-26.5 | 117.7-122.4 | 459-461 | **Road baseline, arch.** Run 1 dropped. |
| j | 2026-11-21 | c9aee8436 | roads07-laptop-1..4 | ThinkPad | laptop | Mobile, window, scale 0.7 | roads 3 | warm | 4 (3) | 11.2-11.6 | 31.1-34.5 | 512-579 | **Road baseline, ThinkPad.** Run 1 dropped. Scale set locally. |
| i | 2026-11-21 | 9d6cb4ccf | perf35-arch-1..2 | arch | full | Forward+, window | roads 3 | warm | 2 (1) | 24.0 | 114.9 | 611 | After PERF.35. Run 1 dropped, one run kept. |
| j | 2026-11-21 | 9d6cb4ccf | perf35-laptop-1..2 | ThinkPad | laptop | Mobile, window, scale 0.7 | roads 3 | warm | 2 (1) | 10.7 | 25.3 | 610 | After PERF.35. **Not in tour-results.md** (branch perf/perf35-tours). Run 1 dropped; kept run had 921 MB swap. |
| k | 2026-12-07 | 28bf5e34e4 | main-28bf5e34e4-a..b | test machine | full | Forward+, off screen (cage) | roads 3 | warm | 2 (2) | 15.9-16.4 | 22.6-22.8 | 401-406 | Main the night before; held past 100 ms 54-64. |
| k | 2026-12-07 | 151fe3ff5 | arch-full-151fe3ff5-a..b | test machine | full | Forward+, off screen (cage) | roads 3 | warm | 2 (2) | 16.4-16.5 | 22.4-23.4 | 403-433 | Same code as m and n. Mirkwood GPU 15.3-16.8 ms. Held past 100 ms 50-58. |
| l | 2026-12-07 | 151fe3ff5 | arch-laptop-151fe3ff5-a..b | test machine | laptop | Forward+, off screen (cage) | roads 3 | warm | 2 (2) | 17.7-18.0 | 29.0-29.1 | 295-465 | Mirkwood GPU 16.4-16.9 ms. Held past 100 ms 17-24. |
| m | 2026-12-07 | 151fe3ff5 | laptop-laptop-151fe3ff5-a..b | edit machine | laptop | Forward+, off screen (cage) | roads 3 | warm | 2 (2) | 5.8-7.0 | 14.0-15.5 | 1339-3275 | First edit-machine row on the roads route off screen. Mirkwood GPU 37.7-41.8 ms (test machine 16.4-16.9). Main-thread `dress.lay` 66 s against 0.5 s on the test machine. Held past 100 ms 291-315. |
| n | 2026-12-07 | 151fe3ff5 | laptop-full-151fe3ff5-a..b | edit machine | full | Forward+, off screen (cage) | roads 3 | warm | 2 (2) | 2.4-3.2 | 3.9-4.7 | 2166-5116 | Bree and Mirkwood GPU 136-139 ms a frame: the GPU is the limit. |

Notes on the sources:

- The table has no renderer or display column. Those here come from PERF.1's text and the commit log.
- A row's commit is not always the code that ran. `roads-arch` names a93c390da, which is on no pushed branch (PERF.1: main
  510ed7488 plus the tour tools). `roads07-laptop` names c9aee8436, but ran the `roads-laptop` code with the scale changed
  locally. `baseline-laptop-full` and `laptop-fp` name later commits with no change under `src/`, `bake/` or `data/` from
  f5aabb649.
- PERF.1's rule: a move counts above the larger of twice the noise and 5 %, with most legs agreeing.

## 3. Changes

Oldest first. **Status was checked against git on 2026-11-24**, not taken from ticket marks. "Landed" means the commit is on
`origin/main`. Before and after are as the source measured them, usually one view on one machine, and are not tour numbers
unless they say so.

| Date | Change | Status | Before -> after | Source |
|---|---|---|---|---|
| 10-23 | Land shader: same look, less work (rock, snow and ground pictures skipped where they cannot show) | Landed per performance.md, which names no commit | ThinkPad, room 7014: ~140 -> ~87 ms GPU | performance.md |
| 10-23 | Land bake: nearby ground colour baked instead of drawn live | Landed (warm-up 06f8e2264) | ThinkPad, 7014: nearest land ring ~64 -> ~17 ms | performance.md |
| 10-23 | Cheaper land vertex stage | Landed (ebe68a40c) | <= 1 ms, within noise: **no real gain** | performance.md |
| 10-23 | Wall and room lookups remembered; kits read ahead | Landed (8f7360558) | arch, Bree + Fornost: room.sides -19 to -22 %, room.build -8 to -11 % | performance.md |
| 10-23 | Room words read on a worker; KitWarmer sweeps less often | Landed (49c2f0806); the word reading was later replaced by FEAT.126 | KitWarmer 3.9 -> 0.9 s over the walk | performance.md |
| 10-23 | Two crashes from those memos fixed | Landed (3b5905107) | Correctness only, no speed change | performance.md |
| 10-24 | Adaptive land mesh: fine triangles only at cliffs | Landed (86cd6c47d, b41e3afde) | 1.4 M -> 0.32 M triangles; ThinkPad 64-70 -> 45-46 ms; arch 16.1 -> 11.4 ms | performance.md |
| 11-20 | FIX.572: land shader compiles again on Intel | Landed (546f6941d) | 10+ min or never -> 27.5 s + 7.8 s cold | FIX.572, FIX.573 |
| 11-20 | FIX.573, FIX.581: land bake waits for its shaders without freezing; warm-up no longer stays off | Landed (0c8c28806) | Compiled in 79.7 s in the background, no frame over 500 ms from the land. Fps not measured | FIX.573 |
| 11-20 | FIX.578 part 1: forest filler cut into small cells, so far trees cull and thin out | Landed (d8c9e3f23) | ThinkPad GPU: zoomed out 101 -> 81 ms, Bree 99 -> 71, Mirkwood arrival 517 -> 467 | FIX.578 |
| 11-20 | FIX.578 part 2: the warm-up learns and pre-reads the model files of each area | Landed (27e24a422) | ThinkPad, Bree walk, main-thread cold reads: 104 / 1,757 ms -> second walk 68 / 199 ms | FIX.578 |
| 11-20 | FEAT.327: render scale 70 % by default on integrated GPUs | Landed (16f699ef7) | ThinkPad GPU: Bree 34.2 -> 18.0 ms, open land 28.8 -> 15.8, forest 23.6 -> 17.6 | FEAT.327 |
| 11-21 | PERF.1: the load test tour; road route added the same day | Landed (39f0a1c1b, 714ab5b52) | Measuring tool, no game change | PERF.1 |
| 11-21 | FIX.591: laptop preset scale 0.67 -> 0.7 | Landed (9dd2849b9) | Tour, sets h and j: walk 10.8-11.3 -> 11.2-11.6, stay 32.7-34.0 -> 31.1-34.5: **within noise** | PERF.1 |
| 11-21 | PERF.35 steps 1 and 2: the new model set, trees at two levels (light and full) | Landed (f113f8d00, bake 91bba94fa) | Tour: arch walk 26.1-26.5 -> 24.0 (-8 to -9 %). ThinkPad stay 31.1-34.5 -> 25.3 (-19 to -27 %); ThinkPad walk 11.2-11.6 -> 10.7 (-4 to -8 %, not a clear change by the rule). **Slower** | PERF.35 on `perf/perf35-tours` |
| 11-21 | Tour refuses a stale class cache (an earlier try drew without textures) | Landed (9d6cb4ccf) | Measuring fix; the bad run's rows were never kept | PERF.35 |
| 11-23 | FIX.622: HUD corners drawn in 4 draw calls instead of 1,024 | Landed (b96f61b31) | Hiding the whole HUD saved 0.1-1 ms of render CPU, no clear GPU change. **No tour.** `draws` drops by ~1,000 from here | FIX.622 |
| 11-23 | FEAT.212: cave shell, baked cave rock in compressed tiles | Code on main (`poc/cave-shell-v2` merged); its ticket's hand-over is stale, and how much of it draws in the shipped world was not checked | Pilot, 69 rooms: 298 KB packed, worst tile 15.9 ms on a worker, 1.4 ms on the main thread. **No tour** | PERF.36 |
| 11-23 | PERF.36: streamed tiles | **Branch** `perf/36-tiles`, not landed | See section 5 | PERF.36 on the branch |
| open | PERF.35 step 3: retire the old tree kits and code shapes, wheat, light barriers | **Not done**: main's data still names the Evolution kit | Not measured | PERF.35 |

**The other PERF tickets have no code on main.** A search of main's commit messages finds code only for PERF.1 and PERF.35.

- Partly done through PERF.35: PERF.6 (trees), PERF.7 (greenery), PERF.26 and 27 (walls and rocks, side pieces only),
  PERF.29 (gate leaves).
- Open, not started: PERF.2, 3, 4, 5, 8, 9, 10, 11, 13, 14, 15, 16, 18, 19, 20, 21, 22, 23, 24, 25, 28, 30, 31, 32, 33.
- Folded into others: PERF.12 (into 3), PERF.17 (into 9). PERF.34 is the overview.

## 4. Discussion

**What moved the numbers.** Before the tour existed, the big wins were on the GPU side of the land: the shader, the land
bake, the adaptive mesh and the 70 % render scale on the ThinkPad. Those were measured view by view, so they cannot be added
up or set against the tour.

**What did not.** The cheaper vertex stage gave nothing. Render scale 0.67 to 0.7 is invisible in the tour. PERF.36's
dressing work is a large local win that does not yet show on the whole walk.

**What made it worse.** The new model set, the only change measured by the tour from before to after. It costs arch 8-9 %
on the walk and the ThinkPad at least 19 % standing. It was a deliberate look upgrade, and step 3 is still to come, but
nothing so far has won this back. Between the two measured commits there are also a few other fixes (FIX.591, FIX.593,
FIX.597) and a new bake, so not every percent is proven to be the models.

**Renderer.** On the ThinkPad, Forward+ against Mobile on the same code: stay 52.6-52.7 against 138.8-142.0 fps, walk
45.9-46.2 against 88.6-93.5. Mobile stays the ThinkPad's renderer. On arch the two are close (sets c and g).

**Noise.**

- arch: about 2 % on repeat runs (road route). The older Forward+ route measured up to 4 %.
- ThinkPad: about 5 % on the road route. On the full preset the walk varied by 17 %.
- A first run after a bake or import is slow and is thrown away.
- Ignore `draws` across FIX.622.

**Open questions.**

- What does main measure today? Nothing has been toured since 9d6cb4ccf.
- Why do the light models cost the ThinkPad's GPU so much in Mirkwood?
- Does the ThinkPad's 921 MB of swap in the kept PERF.35 run change its result? PERF.2 (memory budget) is still open.
- How much of the walk can PERF.36 win once woods are baked? This is unproven.
- The perf35-laptop rows should land in tour-results.md. `perf/perf35-tours` holds them, plus the same 8 arch rows now
  merged here, so that branch will overlap this file when it lands.

## 5. In progress: PERF.36 streamed tiles

Branch `perf/36-tiles` at a17a525b3, pushed, **not landed**.

**Built.** One TileStore and one worker TileLoader. Cave rock reads through them, and the dressing of open land is baked
and replayed (552 rooms on the Bree road).

**Measured** (arch, headless, full preset, Bree road leg, two runs each side). Main-thread dressing of those rooms:

| | Before | After |
|---|---|---|
| Total | 13.4 s | 1.1 s |
| Median a room | 11.2 ms | 0.7 ms |
| 99th percentile | 37.0 ms | 4.1 ms |
| Worst | 80.7 ms | 41.4 ms |

**Not proven.** The walk as a whole did not measurably change: main-thread CPU 44-47 s before and 44-45 s after; worst
frame 396-429 ms before and 462-488 ms after, inside the noise. The rooms still planned live (woods, feature rooms) now
dominate, at a 24.6 ms median. There is no window or GPU benchmark yet.

**Remaining.** Release wiring, a bake per tree kit, woods, feature rooms, side pieces, indoor rooms, clutter, then window
tours on both machines.

**Baseline for the window tour** (agreed with the user; no fresh "before" run needed): `roads-arch-2..4`, walk 26.1-26.5,
stay 117.7-122.4. Checked against the file: these numbers are runs 2-4. Run 1, thrown away as a warm-up, was walk 25.9 and
stay 122.9, so the range over all four runs would be 25.9-26.5 and 117.7-122.9.

This baseline predates PERF.35, so an after-run on a branch containing PERF.35 will include the model set's slowdown. To
judge PERF.36 alone, compare with `perf35-arch-2` (walk 24.0, stay 114.9) as well, and keep in mind that main has moved on
since then.

## 6. How to add to this document

- **Every load test:** add its rows to [tour-results.md](tour-results.md), and one row to the table in section 2, with its
  Set letter. A new route, renderer, display, preset or machine gets a new letter. Say which runs were dropped and why.
- **Every performance change:** add one line to section 3 with its status and its before and after, or "not measured".
- Update section 1 when a newer trustworthy run exists. Never call two rows a gain or loss unless they share a Set letter.
