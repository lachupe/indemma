# 0404 — The game requires a models cache and a constructed-rooms cache of 4 to 8 GB each, sized from free memory at start
Status: accepted, amended 2026-12-16 (the models cache has no size limit; every model is preloaded)
Date: 2026-12-16   Decided by: the user (proposal by the Loading session, accepted the same day)
Tags: memory, perf, streaming, start-up   Tickets: FIX.1196, PERF.127, PERF.128, PERF.129, PERF.130, FEAT.651, PERF.131, PERF.2

## Evidence
The user, 2026-12-16, in order:

> "Slow loading of the walls is still an immense issue. And sometimes models."

> "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be
> played". I think we need this additional "Loading" section, we just totally miss it and struggled later, because we
> keep loading everything on the fly."

> "We should be capable of checking out free memory, create a cache, preload, construct models. I mean, this last bit
> with construct, prepare and keep models ready should work well even if memory gets swapped out. May be we should just
> say that we REQUIRE like 4Gb to 8gb for models cache and 4gb to 8Gb for constructed rooms cache. Does that make sense?"

On the proposal (this record, the plan `docs/plan/loading-track.md` and its tickets): "Sounds good, file tickets (see
new methods), start first tickets".

## Context
The loading study (indemma-knowledge `studies/loading-1216/`, measured on the test machine) found that walls are late
for three reasons: model reads stall about 7.5 s behind the cold shader warm-up (77 files in flight that read in 0.3 s
alone), the kit meshes are copied and given far levels on the main thread (5.7 ms median a model, 27 ms at p95), and
KitLoad releases a model 60 s after its last use (178 releases in one Bree walk). Every placed model together costs
1.36 GB (RAM plus video), every model 2.29 GB. The game held about 5.5 GB at start.

Until now the room cache's size was the game's share of the RAM less what the game holds beside its rooms (ADR 0244),
lowered by a preset ceiling (ADR 0316: Minimum 2 GB, Laptop 3 GB). Models had no budget of their own: KitLoad read them
on demand and released them after `HOLD_MSEC`.

## Decision
1. The game has two caches with a required size each: the **models cache** (loaded model files and the meshes made from
   them) and the **constructed-rooms cache** (built rooms, today FrameCache's entries). Each is between **4 GB and 8 GB**.
2. Both are sized from the memory free at start (MemAvailable plus what the game itself holds, so the size stays put as
   the game grows): together they take at most half of it, split evenly, each clamped to 4-8 GB. `MemoryBudget` stays the one
   owner of the numbers (fact `memory.room_budget`, and a models row beside it).
3. The **minimum requirement** is the two floors plus the game's own memory: about 14 GB of RAM (4 + 4 + ~5.5 GB). A
   machine with less RAM runs with the floors and its start line says it is under the requirement; it is not refused.
4. The models cache loads **every placed model** of the release (the release's asset list) in a "Loading models · N / M"
   step at start, beside the shader warm-up, and never releases them (PERF.127); the step stops keeping and reading more
   once what the kept models hold (their meshes and textures, counted from the files themselves) reaches the models
   cache's size. Models outside that list (named pieces, live edits) keep KitLoad's 60 s
   release. A model that was swapped out or evicted costs a file read, never a
   rebuild: its derived meshes come ready from the bake (PERF.128).
5. A constructed room evicted from RAM or swapped out reloads from a disk level of the rooms cache in the user folder,
   not rebuilt (PERF.129).
6. Play opens only when the start room has no stand-in (PERF.127). The shader warm-up's own gate (ADR 0242) is
   unchanged.

## Amendment, 2026-12-16 (the user, on the review of the first build)
> "Why does 1 matter or care about the zone or me leaving? I said, I want everything to be loaded before we actually
> let player in. May be as expection we will let players in before without shaders, but models should be loaded, i
> think. So, this is a job we do before playing starts."

> "2 I didnt get the point. If there are some threading issues due to godot - do this in C++?"

> "3 Didn't get this one either. Skip the 4Gb, just make sure we always preload all models"

So, replacing the parts of items 1, 2 and 4 above that size the models cache:
- The **models cache has no size limit**: every model the world can use is always preloaded, in the Loading step,
  and kept for the session. That is the placed models of the release first, then every model with a stand-in row
  (`data/render/model_stand_ins.json`), the room pictures, and every shipped body and animation library (the release's
  `assets/creatures/` and `assets/animations/`). The start line reports the memory the
  game holds once they are in; nothing stops at a size.
- Play opens only when every listed model is in. Shaders may still finish after entry (ADR 0242's gate stays); models
  may not. A model read after the step ended is a bug: KitLoad counts it (`after_ready`) and warns once a file.
- The constructed-rooms cache keeps its 4-8 GB size from item 2; the requirement of item 3 stands as filed.
- C++ is not needed: the stall was the engine's shared worker pool (FIX.1196), and the model reader already has its own
  thread; the game's own pool jobs are bounded so the engine keeps threads of its own.

## Why
The user's words above: everything ready before Play, and kept ready even when the machine swaps. The study shows the
whole placed set fits in under a third of the models floor, so a fixed reservation removes the waits without risk.

## Consequences
- Revises in part ADR 0244: item 1's "share less what the game holds" no longer sets the room cache's size; this
  record's item 2 does. ADR 0244's low-water rule (item 2) and the start line (item 4) stay.
- Revises in part ADR 0316: the preset ceilings below 4 GB (Minimum 2 GB, Laptop 3 GB) no longer apply; a preset may
  not lower the rooms cache under the 4 GB floor. The presets keep their other rows.
- KitLoad's 60 s release (`HOLD_MSEC`) ends for everything in the models cache. PERF.118's hot list and read-ahead
  matter only for files outside it.
- The minimum-spec text (FEAT.569) states the 14 GB requirement.
- Plan and topic acceptance: `docs/plan/loading-track.md`. Shader pre-compilation is not part of this decision; it
  belongs to PERF.18's session.

## Sources
indemma-knowledge `studies/loading-1216/README.md` and `models-ranked.csv`; raw runs `<storage>/loading-1216/`;
PERF.2; `src/runtime/world/memory_budget.gd`, `src/runtime/render/kit_load.gd`.
