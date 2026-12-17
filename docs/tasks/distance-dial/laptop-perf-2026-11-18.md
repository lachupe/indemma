# The ThinkPad: what limits the frame rate (measured 2026-11-18, World scale + performance track)

Follows the study on arch (storage/perf-laptop-1118/REPORT.md on arch). Raw runs: storage/perf-laptop-1118/ on the ThinkPad. Commit 9824a5b50 (main), Godot 4.7.2, Mobile/Vulkan, Intel ARL iGPU,
headless cage at 1920x1080. **A busy machine**: load average 4-18 during the runs (another session's python at 100 %,
`go test -race` builds, the S1 scanner at ~90 % of a core, Chrome). Numbers are for ranking, not for a table.

## What limits the frame: the GPU, at a power-limited clock

- The iGPU ran at **190-300 MHz average of 2100** while 90 %+ busy. Throttle reason: **PL1**, the package's sustained
  power limit, which the firmware sets to **13 W** in the platform profile `balanced` (intel-rapl-mmio long_term 13 W;
  the MSR copy's 57 W is overridden; short term 57 W). AC on, GPU SLPC profile `base`. Not heat: the package was at 58-64 C.
  The GPU's clock even fell under its own floor (rps_min 800 MHz, actual 250-300): the power limit wins.
  The CPU and GPU share the package budget, so whatever else runs (builds, scanner) takes GPU clock away.
- With the world drawn (rp3), frames are GPU-bound by a wide margin: renderer CPU 2-19 ms, GPU 138-218 ms.
- Same-view repeats swing 31-100 ms of GPU (frame_cost `base` rows) as the clock moves: the clock is the multiplier.
- Geometry grew 3-5x since the L1 run of 2026-10-29 (before the dial):

| view (rp3, a fresh profile: the game's default settings, not the Laptop preset) | visible prims L1 (10-29) | visible prims today | draws today | GPU ms today |
|---|---|---|---|---|
| Bree street 117089 | 0.15 M | 0.48 M | 127 | 138 |
| zoom 150 | 3.4 M | 6.85 M | 2139 | 218 |
| first person, town | 0.93 M | 4.33 M | 1517 | 173 |
| open 117708 | 0.11 M | 1.02 M | 121 | 183 |

So: **1. GPU throughput at the power-limited clock** (machine, not code), **2. primitives** (the dial's far counts and
whatever else has grown since 10-29: what FEAT.300's budget caps). Draw calls are modest; CPU per frame is not the limit.

## Where the GPU time goes in Bree (frame_cost_probe, 117089, render scale 0.67, props near, fc2)

Once the clock settled the base was ~22 ms GPU (the first rows, 100 -> 31 ms, are the clock climbing: drop them).
- **Not fill-bound here**: `half_resolution` 22.65 vs base ~22 ms (no gain); render scale is not the lever in Bree.
- **Primitives are the side kits'**: `hide_scatter` (SideDraw's kit walls) takes visible primitives 494 k -> 60 k
  (88 %), 3.2 ms (15 %); census: one mannish wall kit 68 k triangles in 36 instances. Props without LODs: shelf 74 k
  triangles in 16, crops 71 k in 35, flowers 69 k in 27 (`with_lods=0`).
- Trees: `hide_trees` 0 (Bree has none); the dial's far counts weigh in zoomed and forest views (rp3: 6.85 M visible
  primitives at zoom 150), which this run could not measure (the forest hang).
- Shadows: the sun's shadow on in the probe's own settings; `sun_shadow_off` within the noise.
- The rows lights_off, post_off and shadow_filter_hard read +20-35 ms: noise of the clock (the base around them moved
  the same way); not real costs.

## So, the bottleneck, in order
1. The GPU's clock under the package power limit (190-300 MHz loaded, 2100 possible): every number above scales with it.
2. Geometry: side-kit walls and LOD-less props in towns (88 % of Bree's primitives), the dial's far ranks in zoomed and
   forest views (FEAT.300's budget: the Laptop tier's far counts capped; classic trees get a far level).
3. Start-up: the warm-up cap (300 s) and the forest hang with the warm-up off.

## Probe faults found on the way (tickets proposed)

1. **The probes measure an empty view on a cold start.** With the shader warm-up's default on this adapter
   (`hold=hidden`), a fresh probe data folder holds the load up to SET_CAP_MS (300 s) and keeps the camera seeing nothing
   while render_probe and frame_cost_probe measure: every row `vis_draws=0 vis_prims=0`, GPU flat at 4-5 ms (rp2, fc).
   The probes must wait for the warm-up (`ShaderWarmup.holding_view()`) or refuse to measure, and headless_gpu_run's
   fresh data folder needs the user's `cache/spaces` (the load went 305 s -> 32 s with it).
2. **Forest 3162 never finishes building with `--warm-up=off`** (rp3, fc2-forest-hang): after "Building the land: 85
   rooms" no frame for 10-25 minutes, two WorkerThreads spinning, the main thread waiting on them; cold and warm caches
   alike. Bree and Hummock Lane are fine. Could not take a backtrace (ptrace_scope 1).
3. The user's own starts here: warm-up 23 s from the caches, 54 s compiled, and twice **300 s, stopped by its time cap**
   (logs/godot.log). A first start or a Mesa update costs the player five minutes.

## The user's renderer.cfg on this laptop is not the Laptop preset

`[indemma]`: tree_detail full, tree_kit classic, shadows off, land_detail low, fine off, auto_render_scale 1.0,
`scaling_3d/scale=1.0` (the preset's is 0.67). REPORT.md item 5: the preset leaves rows unset.

## Machine advice (the user's choice; memory: performance profile crashed this machine on 10-07)

- The 13 W sustained limit is the platform profile `balanced`; `performance` raises it (the user chose balanced on 10-07
  after crashes under performance). Not changed by me.
- Fewer background jobs while playing (the S1 scanner and builds share the package power).

## Raw runs (on the ThinkPad, storage/perf-laptop-1118/)

rp2 (3D hidden, warm-up on), rp3 (world drawn, warm-up off, forest hung), fc (3D hidden), fc2-forest-hang, fc2 (Bree,
warm-up off, user's caches), warm/ (the shared data and cache folders: the user's shader, Vulkan and Mesa caches copied).
