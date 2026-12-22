---
id: "PERF.1"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.329"]
owner: "unassigned"
closed: "2026-11-27"
---

# PERF.1 — a load test tour (Blue Mountains, Shire, east of Bree, Mirkwood), the yardstick for every PERF ticket
## Goal and scope

A repeatable demo run: spawn in the Blue Mountains halls, walk 20 rooms; move to the Shire, 20 rooms; east of Bree, 20 rooms; Mirkwood, 20 rooms (Fangorn too if cheap). Not the whole of Arda: four contrasting places, the moves between them break the read-ahead on purpose. Built on what exists (tools/long_frames_probe.gd play walk, the frame log's phases, frame_cost_probe's census and hides).

## Design (2026-11-21)

Built on `tools/long_frames_probe.gd` (its frame timing, FrameBudget owners, KitLoad and pipeline counters) as a new
mode `--tour=FILE`, run by `tools/perf_tour.sh`; `tools/perf_tour.py` turns the run's TOUR lines into rows of
`docs/perf/tour-results.md`.

**The route** (`tools/perf_tour.json`, room ids of the map; a leg is a start room and a walk):

| Leg | Start room | Walk |
|---|---|---|
| blue_mountains | 39 Trader's Way (the dwarves' halls, the spawn) | 20 rooms |
| shire | 2432 Hobbiton Central | 20 rooms |
| east_of_bree | 117089 Old East Road (the probes' usual start) | 20 rooms |
| mirkwood | 8778 Old Forest Road | 20 rooms |
| fangorn | 20326 Fangorn Forest (cheap: one more leg) | 20 rooms |

The game opens in the first leg's room (the spawn). Each later leg begins with a relocation, as a recall would: it
breaks the read-ahead on purpose. The walk is fixed by the map alone: from the start, each step to the neighbour by an
exit (no deathtrap, a way back) walked least, ties in the order n, e, s, w, u, d; so the same map walks the same rooms.

**Each leg has three parts:**
1. *arrive*: from the relocation until the window is quiet (nothing pending) or 30 s; `arrive_s` is how long the place
   took to come in.
2. *walk*: 20 steps, **one a second by the clock** (not by frames: a frame-paced walk steps faster on a faster machine and
   so does more work a second; a second a step is a runner's pace in MUME). Loading moves show here.
3. *stay*: 10 s standing in the last room. The steady picture: drawing moves show here (GPU ms, draw calls, triangles).

About 60 s a leg, five legs and the start: **6-8 minutes a run**.

**What the start, the bakes and the caches do to it.** The tour measures the game as a player meets it and waits for
nothing the game itself does not: the start runs its own shader warm-up and settles as the game does (START line, its
pipelines); the land bake starts in play and the KitWarmer reads ahead as they would; the room cache fills over the run.
Each leg's line records where they stand (the land bake's stage, KitLoad's counts, the cache's size), so a reader sees
when a leg paid for them. Caches: every run has its own user:// and shader caches (`storage/perf/tour/state/<machine>-<preset>-<mode>`):
`--cold` empties them first (the cold start, all shaders compiled in play), otherwise the run is warm (the second run on
the same folder). The OS's page cache cannot be emptied without root: a "cold" run is cold for Godot's and the driver's
caches only. The frame cap is off in every run (frame time is what is compared; the preset's cap is a pacing choice).

**Two ways to run, off screen only, never on the user's screen:**
- `--mode=headless`: Godot's headless driver, draws nothing. The scripts' cost alone (room building, loading, waits); any
  machine, cheap.
- `--mode=gpu`: a real renderer off screen through `tools/headless_gpu_run.sh`: cage on the Intel render node on the
  ThinkPad (as on 2026-11-20), Xvfb with the NVIDIA ICD on arch (chosen by what the machine has: cage present -> cage).
  GPU ms, draw calls and triangles come only from this mode. Mobile renderer, 1920x1080 (the ThinkPad's playing size).
Both go through `tools/godot_slot.sh`; on arch the wrapper refuses while `tools/job.sh list` shows a running package.

**What it records (only what decides whether a move helped).** One TOUR line a leg:
- frames: `fps` (frames over the walk+stay's wall time), frame ms `median`, `p90`, `p99`, `worst`; `over50`, `over250`
  (stutter); in the stay alone: `stay_median`.
- long frames by owner: the time of frames over 50 ms summed by their top FrameBudget owner, the three largest
  (`owners=room.dressing:4210,draw:2300,...`).
- GPU (gpu mode): `gpu_ms` median of the main view's measured GPU time in the stay; `draws` and `prims` (draw calls and
  primitives in a frame, median of the stay).
- loading: `arrive_s`; `kit_ms` (main-thread kit.load time) and `kit_worst`; `pipelines` compiled at draw time in the leg.
- memory and disk: `rss_mb`, `swap_mb` (VmSwap) at the leg's end; `majflt` (the process's major page faults in the leg:
  reads from disk or swap it waited on); `io_wait_s` (/proc/pressure/io "some" total over the leg, the whole machine).
- CPU: `main_cpu_s` and `worker_cpu_s` (the main thread's and all other threads' CPU over the leg, /proc/self/task).
Left out on purpose: per-room digests, UPLOAD/readback ledgers, barrier census (the walk probe still has them for diagnosis).

**Presets.** A run is one preset (laptop, balanced, full of `graphics_settings.gd`): the tour writes the preset's rows
into its own user:// (never the user's) before the game starts, the frame cap left off. A PERF ticket runs the tour
**warm, in gpu mode, in the machine's own preset** (ThinkPad laptop, arch full) before and after; all three presets only
when the move is a setting or changes what a preset holds. Every new graphics setting must say in its ticket which value
each preset takes, and the tour row shows the preset.

**The results table** `docs/perf/tour-results.md`: one row a leg and run, plus a `total` row: date, commit, label (the
ticket and before/after), machine, mode, preset, caches, then the numbers above. When a move matters: see the Fable calls below.

**Decided by Fable, 2026-11-21** (one adviser review of the design above; the user may overturn):
- Pacing by the clock is right (equal work a second on both machines makes rows comparable); steps fire on time even
  when the last room is unfinished, and the backlog is recorded: **step latency** (`step_median`, `step_worst`,
  `late_steps`: from a step until the window is quiet again; late = the next step came first), the deciding number for
  loading moves.
- Five legs, 20 steps, 6-8 minutes stay. At 7-8 fps a leg is ~250 frames, so a leg's p99 and worst are two or three
  frames: **decide on the `total` row**, legs only for agreement. The **stay starts when the window is quiet** after the
  walk (`settle_s`, cap 15 s), so walk backlog does not leak into `stay_median` and `gpu_ms`. `walk_fps` and `stay_fps`
  apart. Per-leg p99 is left out of the table.
- Every run is stamped (STAMP lines: hottest CPU zone, CPU clock, AC power, load average at start and end); a throttled
  or unplugged run is thrown away. `io_wait_s` is machine-wide: a validity flag, not a deciding number.
- **Noise and the rule:** baseline = three warm runs of one commit per machine; the noise is their range on the total
  row. A ticket runs before and after back to back in one session, never against an old row. A move counts when a
  deciding number moves more than max(2 x noise, 5 %) and at least 4 of 5 legs agree in sign; between 1x and 2x noise
  both sides run once more; under 1x it does not matter. `tools/perf_tour.py compare BEFORE AFTER` applies it.
- Presets: agreed; the ThinkPad's laptop row decides, arch's full row is the regression check. Caches: warm by default,
  agreed. What "warm" holds: the shader and pipeline caches and the learned warm-up lists (user://kit_misses,
  user://warm_kinds); **no room cache lives on disk** (rooms are built in every run), so room building is measured in
  every run, warm or cold. A code change can make the warm caches stale: each side's first run after a change is a
  priming run, thrown away, or run with `--cold` on both sides.

**Answers to the user's questions (2026-11-21).** Build: a mode of the walk probe, not a new tool; the start, the land
bake, the KitWarmer and the caches run as in the game and are recorded, not waited for. Stay: 20 rooms a second each,
then 10 s still, in five places, 6-8 minutes a run. Run: headless for script costs anywhere, gpu mode off screen for
drawing (cage on the ThinkPad, Xvfb+NVIDIA on arch). Data: the list above. Presets: one per run, the machine's own for
every ticket, all three for setting moves.

## How a PERF ticket runs it

On each machine, before and after, back to back, warm, gpu mode, the machine's own preset (arch through `ssh arch`, in
the branch's worktree there, while `tools/job.sh list` shows no running package):

    tools/job.sh run tour-before -- tools/perf_tour.sh --mode=gpu --preset=laptop --label=PERF.N-before   # ThinkPad
    tools/job.sh run tour-before -- tools/perf_tour.sh --mode=gpu --preset=full --label=PERF.N-before     # arch
    ... the change ...
    tools/perf_tour.sh --mode=gpu --preset=... --label=PERF.N-after
    tools/perf_tour.py compare PERF.N-before PERF.N-after --machine=HOST --noise=<baseline range %>

The rows land in `docs/perf/tour-results.md` of the worktree it ran in (copy arch's rows into the branch); the raw run
stays in `<storage>/perf/tour/runs/`. `--legs=shire,mirkwood` for a quick look while working (not for the table's
verdict); `--mode=headless` for script costs alone; `--cold` for a start with empty caches.

## First runs (2026-11-21, commit 29624ab79/dbf7ed874, gpu mode, off screen, cold: each machine's first)

| total | ThinkPad, laptop preset | arch, full preset |
|---|---|---|
| wall time (with the start) | 461 s | 372 s |
| start: loading ms, warm-up kinds | 196,474, 67/122 | 75,082, 121/122 |
| walk_fps / stay_fps | 41.8 / 48.4 | 22.4 / 30.3 |
| stay_median ms / gpu_ms | 15.6 / 13.8 | 23.4 / 6.9 |
| step_median ms, late steps of 100 | 109, 19 | 259, 29 |
| over50 / over250 frames | 703 / 10 | 1,730 / 33 |
| arrive_s (four relocations) | 66.2 | 85.6 |
| kit.load ms (worst frame) | 6,075 (5,734, east of Bree) | 1,999 (351) |
| pipelines compiled in play | 507 | 0 (counter fixed after this run) |
| rss / swap MB, major faults | 7,939 / 613, 58,634 | 8,255 / 0, 6 |
| long frames' top owners (ms) | room.build 15,483, draw 10,019, kit.load 5,947 | draw 141,497, room.dressing 6,625, side_draw 4,641 |

Slowest legs: Fangorn (late steps 16 and 19 of 20: a step never comes to quiet within its second) and east of Bree
(arch stay 81 ms at 662 k primitives; Fangorn full preset 1.8 M). On arch the main thread's `draw` phase owns the long
frames while the GPU takes ~7 ms: the cost is on the CPU side of drawing (a lead for PERF.16/PERF.20). Not yet a
baseline: Fable's rule wants three warm runs of one commit per machine first (the noise).

## Acceptance

- One command per machine (ThinkPad, arch), off screen, warm and cold caches.
- Reports per place: frame median, p90, p99; long frames by owner phase; GPU ms a frame; draw calls and triangles; memory (RSS and swap); time waiting on the disk; worker CPU.
- A results table (one row per run: date, commit, machine, settings) every PERF ticket appends to, so it shows which moves matter and which do not.

## Validation

The load test tour itself: run on both machines, the first rows of its table.; quick gate.

## Decisions and evidence

The user, 2026-11-21: "Every change should come with the performance / load test execution. I want to know which moves improve performance and which do not matter."
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

### Laptop noise baseline (2026-11-21, laptop PERF session)
Four warm gpu/laptop tour runs of main f5aabb649 back to back on the ThinkPad, on AC (rows baseline-laptop-1..4 in
docs/perf/tour-results.md). Run 1 thrown away (1.2 GB swap from before the run, worst frame 2.0 s). Runs 2-4 total row:
stay_fps 138.8-142.0 (2.3 %), p90 21.2-21.8 ms (2.8 %), walk_fps 88.6-93.5 (5.5 %), median 6.0-6.4 ms (6.5 %),
late_steps 11-12, over50 89-101, worst 169-176 ms; temperatures rose 79 > 90 C over the three. NOISE on the ThinkPad =
3 % on the stay numbers, 6 % on walking and the median: compare with `--machine=dmitrijs-barbarins-thinkpad-t14
--noise=6` (a move counts above max(2 x 6 %, 5 %) = 12 % on the walk numbers; run before and after with the laptop at
the same temperature where it can be helped). Per leg: Fangorn the slowest (stay 34-43 fps, median ~27 ms, GPU ~20 ms,
10-11 of 20 steps late, 98k faces drawn), east of Bree next (stay 71-79 fps, GPU ~7 ms); the rest stay at 170-210 fps.
The laptop preset (classic Kenney trees, no shadows, render scale 0.67) is far lighter than arch's full preset: these
numbers are not comparable with arch's, nor with the cold PERF.1 run (507 pipelines compiled in play, 0.6-0.8 GB swap).

### ThinkPad full-preset baseline (2026-11-21)
Four warm gpu/full tours of f5aabb649 on the ThinkPad, on AC (rows baseline-laptop-full-1..4). Run 1 thrown away (this
preset's caches were empty: worst frame 4.1 s, 0.1 GB swap). Runs 2-4 total: stay_fps 59.3-61.0 (3 %), late_steps 32-34,
walk_fps 35.9-42.4 (17 %), median 10.3-11.6 ms (12 %), p90 51.4-57.3 (11 %). The walk spread is the Shire leg (45 vs
73-75 fps) with the CPU clock at 2.2-3.5 GHz: the full preset is CPU-bound enough that the clock shows. NOISE = 3 %
stay, ~15 % walk/median: on this preset compare the stay numbers and late steps, or run more tours. Per leg, very
stable: Fangorn walk 9.7-9.8, stay 13.2-13.5 fps, median 88-90 ms, GPU 42-48 ms, 1.78 M faces drawn, 19 of 20 steps
late; east of Bree stay 18.5-19.5 fps, GPU 45-51 ms, 0.66 M faces. Against the laptop preset on the same machine:
Fangorn 13 vs ~40 fps standing (18x the faces: the ~11k trees_1119 against Kenney's), east of Bree 19 vs ~75; against
arch's full: Fangorn 13 vs 16 fps, so arch is little better there (both draw-bound on the CPU side).

### Which runs, so we test the right thing (the user, 2026-11-21)
"I just want to make sure we test the right thing and properly." / "I'd actually run both presets on both machines,
at least sometimes. Or just run the heavy preset on laptop - this might be interesting to compare later."
- Every PERF ticket: before and after, warm, gpu, each machine's own preset (ThinkPad laptop, arch full), against that
  machine's noise baseline.
- Milestones (a batch of PERF tickets landed, the model set of PERF.35, a release): BOTH presets on BOTH machines
  (laptop and full each on the ThinkPad and on arch), so the heavy preset's cost on the weak machine is seen too.
  The ThinkPad's full-preset baseline is its own (noise measured like the others).
- Shader and loading tickets (PERF.18, PERF.3, PERF.10/11) add one `--cold` run each side.
- Memory (PERF.2) adds a long check: several tours in one game session, swap and memory growth watched.
- The renderer the machine plays (the user, 2026-11-21: "arch feels much better than the laptop"): the tour runs
  `--method=mobile` by default, but arch plays **Forward+** (its user:// renderer.cfg sets no method, so project.godot's
  forward_plus; godot.log: "Vulkan 1.4.357 - Forward+ - NVIDIA GeForce RTX 3060 Ti"), the ThinkPad plays Mobile. The
  arch tours of 2026-11-21 (3060 Ti, not the AMD iGPU: their logs say so) measured Mobile, which arch never plays: arch's
  baseline is redone with `--method=forward_plus` (and arch's PERF runs use it); the ThinkPad keeps mobile.
- ThinkPad laptop preset in Forward+ (the user, 2026-11-21; the only earlier Mobile/Forward+ pair was arch, two towns,
  2026-10-24): 3 warm tours of f5aabb649 on AC (`laptop-fp-1..3`; run 1 compiled the Forward+ shaders, thrown away).
  Runs 2-3 total against Mobile's baseline-laptop-2..4: stay 52.6-52.7 fps against 138.8-142.0 (-62 %), walk 45.9-46.2
  against 88.6-93.5 (-50 %), median 13.2-13.3 ms against 6.0-6.4, p90 43 against 21-22, worst 530-593 against 169-176.
  Mirkwood walk 15-16 fps against 69-74, Fangorn walk 10 against 34-40, stay 21 against 34-43. Every leg slower, far
  beyond noise: Mobile stays the ThinkPad's renderer (renderer-choice.md's iGPU rule holds, now measured). A full-preset
  Forward+ run on the ThinkPad would only be slower still.
- Heat: before and after back to back on the ThinkPad, on AC, at a like temperature (the STAMP column); a throttled
  run is thrown away.
- The user plays the laptop preset once PERF.35 gives it the light trees (on 2026-11-21 their own settings drew the
  full ~11k trees: tree_kit 2k, which has no light copy of the trees_1119 set), so the laptop row is the game they play.

## Handoff / resume

Updated: 2026-11-21
Commit: branch perf/tour-perf1 (holds docs/perf-tickets too)
Implemented: tools/perf_tour.gd (a mode of long_frames_probe, whose load is now load_world()), tools/perf_tour.sh,
tools/perf_tour.py (add, compare), tools/perf_tour.json (the route), docs/perf/tour-results.md (first rows),
tests/test_perf_tour.py.
Validation: one off-screen gpu run on each machine (above); headless smoke on arch; tests.test_perf_tour; quick gate.
Next action: the baseline: three warm runs of one commit per machine (the noise), then PERF tickets before/after.
Blockers / unverified: the pipelines counter of a leg is checked on the ThinkPad only; arch's first row shows 0 from
before the fix. START settled_ms=0 on the ThinkPad (the start-up monitor's, not the tour's) is unexplained.

## Noise baseline, arch (2026-11-21, coordinator)

Four warm gpu/full tour runs of main eef20ab33 back to back on archalpha, arch otherwise quiet (rows baseline-arch-1..4 in
docs/perf/tour-results.md). Run 1 is an outlier: the first tour after a land bake (loading 35 s against ~22 s, walk 28.5
fps against 32.3-32.5): the OS page cache was cold although the tour's own caches were warm. It is left out of the noise.
Runs 2-4, total row: walk_fps 32.3-32.5 (0.6 %), stay_fps 36.2-36.4 (0.6 %), median 22.6-22.9 ms (1.3 %), p90 58.1-58.4 ms
(0.5 %), over50 1447-1474 (1.9 %), worst 448-462 ms (3 %). NOISE on arch: 2 % (3 % for the worst frame), so by the rule a
move counts above max(2 x 2 %, 5 %) = 5 %: `tools/perf_tour.py compare ... --machine=archalpha --noise=2`.
Rule learned: on arch, throw one tour run away after a bake or import (page cache) before the before/after runs.
The ThinkPad baseline is still to run (the laptop's own preset).

## Noise baseline, arch, Forward+ (2026-11-21, coordinator; replaces the Mobile one for arch)

The 2e6f2d10f baseline ran perf_tour.sh's default --method=mobile; arch plays Forward+. Redone at the SAME commit eef20ab33,
4 warm gpu/full tours with --method=forward_plus, arch quiet, run 1 thrown away (rows baseline-arch-fp-1..4).
Runs 2-4, total row: walk_fps 33.8-34.3 (1.5 %), stay_fps 37.1-37.7 (1.6 %), median 20.7-20.9 (1.0 %), p90 56.9-58.9 (3.5 %), worst 449.5-456.8 (1.6 %), over50 1390-1416 (1.9 %).
NOISE on arch (Forward+): 4 %: `tools/perf_tour.py compare ... --machine=archalpha --noise=4`.

## Road baseline in a window (2026-11-21, laptop PERF session; replaces every earlier baseline)

What changed (the user, 2026-11-21): the old legs wandered inside miniatures; the tour is now three road legs, each the
shortest way from A to B (`road_bree_last_bridge` 123 rooms, `road_trollshaws_brolg` 61, `road_crack_mirkwood` 91), a
step every 250 ms ("like spamming"); the town legs stay as `extra`, run only when named. Both machines run
`--display=window`, full screen on their own desktop (the tour forces full screen and logs a WINDOW line), because
arch's Xvfb path capped it near 50 fps (each frame copied back to memory: Blue Mountains GPU 4.7 ms, frame 20 ms; in a
window 228 fps walking). The ThinkPad's cage path is no ceiling, but the user plays in a window, and there the
compositor shares the iGPU (one window tour: GPU ms a frame 9.8 against cage's 4.4), so the window is the baseline.

- arch, `roads-arch-1..4` (run 1 thrown away), main 510ed7488 + tour tools, Forward+, full, 1920x1080: total walk
  26.1-26.5 fps, stay 117.7-122.4; **noise 2 %** (`--machine=archalpha --noise=2`). Bree road walk 29 (frame 34 ms, GPU
  8 ms: the CPU side), Trollshaws walk 29-30, Crack-Mirkwood walk 20 (GPU 14 ms). 265 of 275 steps late at 250 ms.
- ThinkPad, `roads-laptop-1..6`, f5aabb649-era code + tour tools (perf/baseline-laptop 714ab5b52), Mobile, laptop
  preset, 1920x1200 (viewport 1280x800 at scale 0.67): run 1 thrown away (warm-up), run 2 thrown away (load 7.3 at its
  end, Trollshaws walk 57 fps against ~10). Runs 3-6 total: walk 10.8-11.3 fps, stay 32.7-34.0, median 39-41 ms, GPU
  21-22 ms; **noise 5 %** (`--machine=dmitrijs-barbarins-thinkpad-t14 --noise=5`); run 5 has one 4.3 s frame on the
  Bree road. Bree road walk 11-12 (GPU 34 ms), Trollshaws 9.4-10.1, Crack-Mirkwood 10.7-11.1 (GPU 25-32 ms).
- PERF.35 (and every PERF ticket from now): the same command after, compared with these rows. The ThinkPad's runs show
  on the user's screen: only with their yes, on AC, nothing else running.
- After PERF.35 lands (the user, 2026-11-21): the user tests by hand first, then ONE tour on each machine against
  these rows: arch `--preset=full --method=forward_plus --display=window`, the ThinkPad `--preset=laptop
  --display=window`. Raw runs: storage/perf/tour/runs/ on each machine (godot.log, tour.txt, gpu.csv, meta.txt).
- ThinkPad BEFORE at render scale 0.7 (the coordinator, 18:56: PERF.35 also fixes FIX.591, the laptop preset's scale
  0.67 -> 0.7): `roads07-laptop-1..4`, the same code as `roads-laptop-*` with only the preset's scale at 0.7 (local, not
  committed). Run 1 thrown away. Runs 2-4 total: walk 11.2-11.6 fps, stay 31.1-34.5, median 38.9-41.4 ms, GPU 22.8-24.0
  ms: within the 0.67 runs' noise (walk 10.8-11.3, stay 32.7-34.0). **The ThinkPad's before rows for PERF.35 are
  `roads07-laptop-2..4`** (`--noise=5`).
