---
id: "PERF.127"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "0 kit, wall and model stand-ins after the Loading step and after a relocation; warm start at most 2 s longer", "scenario": "The start line shows Loading models N / M and both cache sizes; Play waits for a start room without stand-ins"}
topic_plan: "docs/plan/loading-track.md"
fast_check: "Smokes on KitLoad's pin (never released) and MemoryBudget's two cache sizes (4-8 GB, under-requirement case)"
deep_check: "The walls probe cold and warm, stand-in counts after the start and after a relocation"
implementers: ["f0ffa217-da62-406a-9669-09db27bf1a09"]
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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


### Laptop run 2026-12-17 (evidence)

The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
Report: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, render scale 0.7, BALANCED power mode, ~10 fps, GPU-bound: gpu p50 88 ms, frame p50 98 / p99 639).
models stage ends at 69.0 s on the laptop with 1909 models and 6.6 GB RSS (balanced mode). Sound beds and points are still read after the step (FIX.1236); four Quaternius _Arms outfits have no import on the laptop (FIX.1237).
- Decided by the user, 2026-12-17: "Laptop has 32Gb, throw in more preloads, i guess." RAM may be traded for preloading on both machines (the laptop run used 6.6 GB RSS; storage/perf/laptop-run-2026-12-17-2123.md). Related: PERF.149, PERF.150.

## Handoff / resume

Updated: 2026-12-17 (CET)
Commit: fix/loading-next-1217
Implemented: the Loading models step keeps every model the world can use (no size limit), Play waits for it; landed with
FIX.1196 (ae9d1772a49a). Follow-up on fix/loading-next-1217: the list is every shipped model file under assets/ but
the texture variants (placed order first), and any model file read after Play opened, by KitLoad or anyone else, is
counted (KitLoad.watch_reads over every model file), warned of, written to the startup log (`models_late` rows, the
settled row's `models_late`, the "Start-up ..." line) and fails a tour (perf_tour exits 1; perf_tour.py add refuses
the run). Re-review N3 (a closed reader is reopened by the next session's KitLoad.open()) and N4 (the menu's and the
start screen's Exit went past the window-close branch with get_tree().quit(); they now send the close request, the
one quit path that waits for the reader) fixed.
Validation: kit_load_smoke (late_reads_watched, reader_reopened_for_a_session, rig_pool_reads_through_kit_load added),
architecture_smoke, figure_pool_smoke, startup_monitor_smoke, occupant_bodies_smoke, exit_teardown_smoke,
zone_models_smoke, tests/test_perf_tour.py; walls tour with a made-for and a notable mob (below).
Measured 2026-12-17 on main e5fa0d472e, walls probe (halls then Bree), the test machine with bake packages running
(load average 11-13, so start times are noisy), every creature body and animation library in the list:
- Laptop cold: 1,863 models kept; step from 22.4 s for 69.8 s (ends 92.1 s; loading_ms 86.2 s); "the game holds
  6.3 GB of RAM (4.5 GB more than before the step) and 2.8 GB of video memory".
- Laptop warm: 1,863 kept; step from 10.3 s for 15.9 s (ends 26.3 s; loading_ms 24.0 s); 5.8 GB RAM (+4.1 GB),
  2.8 GB video; settled 75.7 s at 7.1 GB RAM, 3.0 GB video.
- Full cold: 1,863 kept; step from 10.0 s for 39.9 s (ends 49.9 s; loading_ms 43.4 s); 6.5 GB RAM (+4.6 GB),
  2.9 GB video.
- Full warm: 1,863 kept; step from 15.2 s for 26.5 s (ends 41.7 s; loading_ms 31.3 s); 5.9 GB RAM (+4.2 GB),
  3.2 GB video; settled 118.9 s at 6.8 GB RAM, 3.3 GB video.
- Every run: reads after the step 0, stand-ins 0; KitLoad releases 0 but Laptop cold 207 (files not kept, read
  before the step ended). Swap 0 throughout.
- The branch, Laptop warm with "a young ranger" (made_for: Ranger_Meshy) and "Gandalf the Grey" (notable:
  Man_Wizard_Male_Meshy) put in the room after each leg: both bodied from the pool, after_ready 0, settled row
  models_late 0, "MODELS_LATE ... read_after_play=0"; the step kept the same 1,863 files (21.9 s).
Logs: `<storage>/loading-1216/runs/walls-next-*`, table `<storage>/loading-1216/next_table.py`.
Next action: land fix/loading-next-1217
Blockers / unverified: kept models under swap not measured (PERF.128, PERF.2); the laptop's own numbers (PERF.131);
a start with the OS file cache empty not measured

## Carried over from PERF.11 (2026-12-21)

Unmet acceptance: no main-thread load() of a model in the tour, on the ThinkPad and on arch. Allowlist left (figures, PERF.12): retargeted_body x3, rig_pool x1, NatureKit.geometry_of, BodyModel.load_scene(), MaterialLibrary.pin(). The user: "We do have loading in C++, we should just make sure we use it, right?"

## Refresh 2026-12-22

Landed: 24179234cd, 254a40480b (2026-12-16), 56496e7b81 (2026-12-17). "Next action: land fix/loading-next-1217" is over. Open: the laptop's numbers with all six performance switches on, a start with an empty file cache. Reviewed before landing (the record did not say so): LAND (<storage>/reviews/loading-next-1217-review.md).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
