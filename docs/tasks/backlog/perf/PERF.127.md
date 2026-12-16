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

## Handoff / resume

Updated: 2026-12-16 (CET)
Commit: fix/loading-preload-1216 (with FIX.1196)
Implemented: the models step, the kept set in KitLoad, the two cache sizes in MemoryBudget, the placed list
Validation: kit_load_smoke (`kept_models_never_released`), frame_cache_smoke (ADR 0404 caches), startup_monitor_smoke,
tests/test_asset_list.py (Placed); walls probe cold and warm before/after
Next action: land; then check the relocation stand-ins on the landed build
Blockers / unverified: room stand-ins after a relocation (Bree room stand-ins peaked at 3 cold, 6 warm during the walk;
the side stand-ins were 0); the "Loading models" line seen only by the step's state, no picture
