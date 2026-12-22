---
id: "FIX.573"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.573 — Land bake warm-up gives up after 90 s and freezes the frame on an unready pipeline (laptop bake)
Area: land bake (`src/runtime/world/land_bake.gd`), start warm-up (`src/runtime/render/shader_warmup.gd`)
Depends on: FIX.572 (the land shader compiles in under a minute again)

## Goal and scope

The land bake (ring 0 drawn from baked levels, Graphics > Land detail) must never freeze the game while its shader variants
compile. Today `LandBake.warm_step()` waits for the worker threads to stand still for at most WARM_MOST_MS (90 s) per stage,
then frees the hidden pieces and starts baking: the first bake draw needs the `LAND_BAKE` / `LAND_SAMPLED` pipelines, and if
the driver is still compiling them the main thread blocks in that draw until it finishes. On the ThinkPad (Intel ARL, Mesa anv,
Mobile renderer) on 2026-11-20 this froze the game for good twice (the log said "LandBake: the shader variants compiled in
180700 ms (waited out at 90 s)", then no frame). FIX.572 made the compile fast (LAND_BAKE 27.5 s, LAND_SAMPLED 7.8 s cold),
but a slow driver, a hot laptop or a bigger shader would bring it back: the user needs the laptop bake to work.

Same class at the start's warm-up: a wait for idle workers in `ShaderWarmup` Stage.MARK had no cap (FIX.572 capped it at
VIEW_CAP_MS); the start's set is capped at SET_CAP_MS but a capped pipeline still compiles and blocks whatever draws it next.

## Acceptance

- The bake never starts drawing with a variant whose pipelines are not compiled: while they compile, ring 0 keeps drawing
  live (the plain land shader, as before the bake), however long that takes; a small notice ("preparing the land") may show.
- No frame blocks on a land variant's pipeline: verified on the ThinkPad with a cold driver cache (MESA_SHADER_CACHE_DISABLE)
  and, to stand in for a slow driver, a shader made deliberately slow to compile.
- The start's warm-up and the land bake share one rule for "compiled" (the worker threads still, or Godot's own pipeline
  counters), not two waits with their own caps.

## Validation

`tools/land_compile_probe.gd` (FIX.572) for the compile times; a start on the ThinkPad with cold caches, the frame log
(`logs/frames.jsonl`) showing no long frame from the bake; quick gate.

## Decisions and evidence

- Godot cannot cancel a pipeline compile, and quitting waits for it; a draw that needs it waits too. So the only safe way is
  not to draw with a variant until its compile is known to be done.
- Ideas (not decided): poll the workers (WorkerClock) with no time cap but keep ring 0 live meanwhile; or count the
  variants' pipelines (RenderingServer pipeline compilation counters) before switching; the adviser's "STONES_MEAN" plain
  fallback (FIX.572 review) as the cheap always-ready variant.
- Evidence: FIX.572 (runs 1-3 on 2026-11-20, stacks in the Intel driver's compiler, the history of compile times).

## The "compiled" rule (decided by Fable, 2026-11-20)

The first try (wait for all worker threads still, no cap) froze nothing but never baked: on the laptop's cold start of
2026-11-20 (8 minutes of play) the pool was never quiet, the map's own jobs keep it busy. The engine's pipeline
counters count compiles when they are queued, not when they end, so they cannot say "done". Decided: post a marker
task of each priority behind the compiles (both ran: every compile asked for has started), then wait until no worker
thread has been in a long unbroken run (400 ms running or waiting to run, schedstat fields 0 and 1) for 1.5 s: a
pipeline's compile is one thread busy in the driver from start to end, the game's jobs are short. No time cap. Not on
Linux: true at once (the caller's settle wait stands in). Risk to measure: game jobs that run long back to back would
hold it; then hold the game's jobs for a moment (Workers) to test.

## Done (2026-11-20, branch fix/573-land-bake-wait)

- LandBake.warm_step() waits with no time cap (WARM_MOST_MS removed): each stage posts its markers, then waits on
  WorkerClock.compiled(); ring 0 draws live meanwhile, as before. The log line no longer has "waited out".
- One rule for "compiled": ShaderWarmup's own copy of the worker clock (_workers_idle()) removed, and WorkerClock.idle()
  with it; both read WorkerClock.compiled() after their markers.
- Kept: the start's caps (SET_CAP_MS, VIEW_CAP_MS) hold the loading screen, not a draw; past them the rest compiles
  when first seen, as without the pass. The optional "preparing the land" notice is not added.

## Cold starts on the ThinkPad (2026-11-20, MESA_SHADER_CACHE_DISABLE, the pipeline cache set aside)

- Rule 1 (all workers still): 8 min of play, no frame blocked on the bake, but the bake never began.
- Rule 2 (markers + no long run, this branch): "LandBake: the shader variants compiled in 79708 ms", then baking; no
  frame with the land's phase over 500 ms. The long frames left were the main thread's own: model loads from the disk
  (kit.load 1.1-5.3 s, blocked on the disk), room sides at the first view (1.4 s). The logged frames' median 66 ms
  (rule 1's run: 426 ms), the draw phase 24.7 s summed against 108 s; not the same walk, so a hint, not a measure.
- Not tried: a shader made slow on purpose.

## Handoff / resume

Updated: 2026-11-20
Commit: branch fix/573-land-bake-wait
Implemented: see Done
Validation: warmup_default_smoke, quick gate; a cold start on the ThinkPad (see above)
Next action: hand over with FIX.581
Blockers / unverified: a deliberately slow shader
