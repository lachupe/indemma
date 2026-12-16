---
id: "PERF.127"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "0 kit, wall and model stand-ins after the Loading step and after a relocation; warm start at most 2 s longer", "scenario": "The start line shows Loading models N / M and both cache sizes; Play waits for a start room without stand-ins"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "Smokes on KitLoad's pin (never released) and MemoryBudget's two cache sizes (4-8 GB, under-requirement case)"
deep_check: "The walls probe cold and warm, stand-in counts after the start and after a relocation"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
stage: "gate"
branch: "fix/loading-preload-1216"
assignment: {"session": "f0ffa217-da62-406a-9669-09db27bf1a09", "machine": "archalpha", "started": "2026-12-16T19:32:05Z"}
---

# PERF.127 — A Loading models step at start fills a never-released models cache with every placed model
## Goal and scope

Request: the user, 2026-12-16: "Slow loading of the walls is still an immense issue. And sometimes models." and "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be played"." The proposal naming this ticket was accepted: "Sounds good, file tickets (see new methods), start first tickets". All four quotes: [the plan](../../../plan/loading-track.md). The user also: "We should be capable of checking out free memory, create a cache, preload, construct
models. [...] May be we should just say that we REQUIRE like 4Gb to 8gb for models cache and 4gb to 8Gb for constructed
rooms cache."
Outcome: a "Loading models · N / M" step of the start monitor (ADR 0242's one line) loads every placed model of the
release (the release's asset list) into the models cache, beside the shader warm-up, and never releases it. The cache's
size comes from ADR 0404 (4-8 GB from free memory at start, `MemoryBudget` the owner). Play opens only when the start
room has no stand-in.
Depends on: FIX.1196 (built together).
Constraints: ADR 0404, ADR 0242 (one start line; the warm-up gate stays), ADR 0244 item 2 (low water), PERF.118 (read-ahead
only for files outside the cache).

Fact and owner: memory.room_budget (`src/runtime/world/memory_budget.gd:plan`) gains the models cache's size beside the
rooms'; new: a fact row for the models cache's membership (owner KitLoad).

## Acceptance

- The start line shows "Loading models · N / M" while the step runs, M = the placed models of the release's asset list.
- After the step and after any relocation, the start and arrival rooms show 0 kit, wall and model stand-ins (walls probe).
- Play opens only when the start room has no stand-in.
- KitLoad's `released` count never names a model in the models cache; models outside it keep today's behaviour.
- The start line names the models cache's and the rooms cache's sizes, and says when the machine is under the
  requirement (ADR 0404 item 3).
- Unchanged: a warm start no more than 2 s longer than today on the test machine.

## Validation

- Fast: a smoke on KitLoad's pin (a pinned file is never released; the count of pinned files equals the list read) and
  on MemoryBudget's two sizes (clamps 4-8 GB, the under-requirement case).
- Deep: the walls probe cold and warm on the test machine, before and after; stand-in counts after relocation.

## Decisions and evidence

- Study sections 1-5: every placed model costs 1.36 GB together, every model 2.29 GB.
- Decided by the user 2026-12-16 (accepted proposal): "every placed model", "never releases it", "zero stand-ins".

- Built 2026-12-16: `tools/asset_list.py placed` writes `data/render/placed_models.json` (649 models of the release,
  kit files first, then drawn and may-be-drawn pieces by rooms; only existing files). `ModelPreload` (new,
  `src/runtime/render/model_preload.gd`) runs the start monitor's "models" step ("Loading models", unit models):
  `KitLoad.keep` pins each listed file, queued after the rooms' urgent reads; the step ends when every file is in,
  the rooms step is done and nothing is pending, and stops pinning past the models cache's size. Kept files are never
  released (`release`, `sweep` and `settle(false)` skip them); `KitLoad.close()` at the explorer's exit drops them.
  `MemoryBudget.caches` sizes both caches (each clamp(free/4, 4 GB, 8 GB), under-requirement below 14 GB of RAM); the
  rooms ceiling is the rooms cache; the start line names both sizes. ADR 0244's by-game share and ADR 0316's sub-4 GB
  ceilings are removed from the code.
- Measured (walls probe, test machine): kept 649 after the step cold and warm; released 124 / 174 (none kept);
  loading_ms cold 44.9 -> 41.4 s, warm 19.7 -> 20.9 s (within the 2 s allowance); Bree side stand-ins at the end
  4.1 s -> 0 cold, 1.2 s -> 0 warm.

- Review HOLD (Fable, 2026-12-16) and the user's answer the same day (ADR 0404 amendment): "I want everything to be
  loaded before we actually let player in. [...] models should be loaded [...] this is a job we do before playing
  starts." and "Skip the 4Gb, just make sure we always preload all models". Built on the branch:
  - No models cache size: the size check, its measuring and `let_go()` are removed. `ModelPreload.listed()` takes the
    placed models first, then every model with a stand-in row (`model_stand_ins.json`, 1,479 rows) and the bodies the
    zones and races name; the Loading step keeps them all and ends only when every one is in (Play waits; shaders may
    finish after). The step's line reports the RAM and video memory the game holds then.
  - A read after the step (KitLoad or RigPool's own read) is counted (`after_ready`) and warned of once a file;
    smoke `reads_after_ready_counted`; the walls tour's count is in the Handoff.
  - An animated model (gate-door.glb) loads through the Loading step: smoke `models_listed_and_loaded` (the step gives
    the main loop's turns its read needs; it ends with every listed model in).
  - KitWarmer's read-ahead counts only the reads a room asked for, and `want(of_room)` hurries a kept file.
  - The start line names the rooms cache the plan applies (and the size and limit when lower) and says when a hand-set
    `cache_max_mb` was raised to the 4 GB floor; Minimum and Laptop carry 4096 MB.
  - The placed list only orders the reads: `tools/land.sh` does not write or push it after a landing (main stays the
    gated SHA; re-review N2); refresh it by hand with `tools/asset_list.py placed` on a branch. The shipped-list
    snapshot test is removed.
- Re-review HOLD (Fable, 2026-12-16, `<storage>/reviews/loading-preload-1216-rereview.md`), N1: the list missed 42
  run-time bodies (made_for, notables, mobs), the Ladybird and the animation libraries. `listed()` now adds every
  shipped file under `assets/creatures/` and `assets/animations/` (ResourceLoader.list_directory, so the export's
  remaps count; texture variants and tiers left out, as `ModelTextures` picks them); `zone_models`/`races` reading is
  gone. Smoke `models_listed_and_loaded` checks the rule: every shipped non-variant file is listed, and every body
  made_for, notables, mobs, zone_models and races name is listed. `data/players/body-plan.json` is read only by
  `tools/player_bodies.py`, not by the game; its files are under `assets/creatures/`. N6: the step's explain text and
  its default time (30 s) corrected.
  - Kept models in swap are not measured (all runs swap 0); PERF.128 and PERF.2 hold it.

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: fix/loading-preload-1216
Implemented: the Loading models step keeps every model the world can use (no size limit), Play waits for it, reads after it counted
Validation: kit_load_smoke (kept_models_never_released, models_listed_and_loaded, reads_after_ready_counted), frame_cache_smoke, startup_monitor_smoke, graphics_settings_smoke, launcher_graphics_smoke, tests/test_asset_list.py; walls probe A/B above
Measured 2026-12-16, walls probe on the test machine (Laptop preset, machine shared with other sessions), main at
03db3353e7 against this branch, same tour and inputs, two runs each:
- start (loading_ms) cold: main 41.6 / 35.5 s, branch 42.4 / 49.1 s; warm: main 34.0 / 19.4 s, branch 20.7 / 19.3 s;
- first wall after first geometry, cold: main 16.4 / 9.3 s, branch 0.6 / 1.1 s; worst model wait cold 16.6 / 9.7 s ->
  1.3 / 2.5 s;
- stand-ins over the tour: main 147-200, branch 0; KitLoad releases: main 151-260, branch 0; reads after the Loading
  step: 0 (1,717 files kept);
- memory at the tour's end: RAM about 3.6 GB both, video 1.15 GB -> 2.81 GB; the step's line: "1717 models kept; the
  game holds 5.7 GB of RAM (4.0 GB more than before the step) and 2.6 GB of video memory";
- frame times, warm halls leg (median / p99 ms): main 9.3 / 44.5 and 10.4 / 46.2, branch 12.8 / 55.1 and 5.3 / 26.6;
  warm Bree: main 43.5 / 161.1 and 10.9 / 74.8, branch 8.5 / 86.8 and 4.2 / 43.1. The spread between two runs of the
  same side is larger than between the sides (gpu_ms itself moved 1.1-4.5 ms): no regression shown. Table:
  `<storage>/loading-1216/ab-final.txt`.
Follow-ups from the re-review, not needed now:
- N3: a closed Reader stays closed for the process; a second explorer in one process would get stand-ins and an
  instant models step. `close()` should leave a fresh Reader, or `ModelPreload.begin` reopen it.
- N4: a quit not passing the window-close branch leaves the reader unjoined (engine warning at exit, exit 0).
- N5: cold start not shown to be not worse (inside the spread); a start with the OS file cache empty and the laptop
  (PERF.131) unmeasured; memory on a 16 GB machine or a 4 GB card unmeasured.
Next action: land
Blockers / unverified: kept models under swap not measured (PERF.128, PERF.2); the laptop's numbers (PERF.131)
