# 0469 — Models, rooms and the minimap are ready before Play, and stay in memory
Status: accepted, revised in part by 0575
Date: 2026-12-21   Decided by: the user (source decisions 2026-12-04 to 2026-12-20)
Tags: memory, perf, streaming, start-up, hud   Tickets: FIX.1196, PERF.2, PERF.127, PERF.128, PERF.145, FEAT.569, FEAT.651

Note: Accepted (merges four accepted decisions; no new rule).

## Evidence
- 2026-12-16: "I want everything to be loaded before we actually let player in. May be as expection we will let players in before
  without shaders, but models should be loaded, i think."; "Skip the 4Gb, just make sure we always preload all models" (0404)
- 2026-12-20: "Preload the minimap and its data before we let the player in." (0445)

## Decision
**Models** (from 0404 as amended 2026-12-16)
1. The models cache has no size limit. A "Loading models · N / M" step at start loads every model the world can use and keeps it for the
   session: the placed models of the release first, then every model with a stand-in row (`data/render/model_stand_ins.json`),
   the room pictures, and every shipped body and animation library (`assets/creatures/`, `assets/animations/`). Nothing stops at a
   size; the start line reports the memory held.
2. Play opens only when every listed model is in and the start room has no stand-in. Shaders may finish later (ADR 0478); models
   may not.
3. A model read after the step ended is a bug: KitLoad counts it (`after_ready`) and warns once a file. A model outside the list (a live
   edit) keeps KitLoad's 60 s release.
4. The model reader has its own thread, and the game's own pool jobs are bounded so the engine keeps threads of its own.
5. Derived meshes come ready from the bake (PERF.128), so a model swapped out costs a file read, never a rebuild.

**Constructed rooms**
6. Items 6–9 on room sizing and limits revised by [0575](0575-adapt-gpu-detail-to-the-active-card-and-available-shared-memory.md). The constructed-rooms cache is 4 to 8 GB, sized once from the memory free at start (MemAvailable plus what the game holds, so the size
   stays put): a quarter of it, clamped. `MemoryBudget` is the one owner. (from 0404)
7. The requirement is about 14 GB of RAM. A machine with less runs with the floor, its start line says so, and it is not refused. (from 0404)
8. A Graphics preset's `cache_max` row (written by `GraphicsSettings.store_preset()` to `[indemma] memory/cache_max_mb`) may lower the
   cache at once, never under the 4 GB floor; Balanced and Full do not lower it. A file without the row reads as its preset's.
   `MemoryBudget` is its one reader. (from 0316, 0404)
9. Half of what is available, and the low-water bound, still apply after that. (from 0244)
10. The game's own pages in swap over the low-water mark make the plan "low" only while available RAM is also short (under twice the
    mark). What the game holds beside its rooms is the game less the most its rooms held this session. Linux only in
    effect: elsewhere the game's size is unknown. (from 0244)
11. A share set in megabytes by hand stays the cache's own. The start's line says the size and what limits it. (from 0244)
12. For families that moved into baked chunks the constructed-rooms cache holds nothing:
    [0428](0428-rooms-become-baked-chunks-every-room-s-static-parts-made-once-kept-in.md). Its disk level is not built. (from 0404, 0428)

**Minimap** (from 0445)
13. Play waits for the minimap: the room data the active map mode permits is prepared across all levels, and the starting view is filled.
    The character's discovery rules hold. The prepared room data is kept for travel; a change of the character's
    knowledge refreshes what it affects. The visible
    tiles still follow the viewport and zoom.

## Why
Loading on the fly was seen as late walls and models. The whole placed set was measured at 1.36 GB, so keeping it removes the waits
without risk. The budget keeps the machine out of swap in play.

## Consequences
- The logo screen and the wait's display: [0209](0209-the-logo-screen-stays-until-a-character-is-in-online-play-waits-until.md).
- The minimum-spec text (FEAT.569) states the 14 GB.

## Replaces
- 0244: carried in 9-11. Dropped: item 1, "the share less what the game holds" with its floor of rooms sets the size (0404). The physical
  share of 50 % still caps the budget in the code.
- 0316: carried in 8. Dropped: Minimum 2048 MB and Laptop 3072 MB (0404: not under 4 GB; both are 4096 today).
- 0404: carried in 1-8, 12. Dropped: the first text's models-cache size of 4-8 GB (its own amendment); item 5's disk level for
  constructed rooms (0428; PERF.129 closed as superseded).
- 0445: carried in 13.

## Sources
ADRs 0244, 0316, 0404, 0445; docs/plan/loading-track.md; docs/current/world-streaming.md, "The memory budget";
`src/runtime/world/memory_budget.gd`, `src/runtime/render/kit_load.gd`, `src/runtime/app/startup_watch.gd`.
