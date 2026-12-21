---
status: current
checked: 2026-12-16
---
# Loading: preload, cache and keep models and rooms ready

The topic the user opened on 2026-12-16 ("I think we need this additional "Loading" section, we just totally miss it
and struggled later, because we keep loading everything on the fly"). The decision is
[ADR 0404](../adr/archive/0404-the-game-requires-a-models-cache-and-a-constructed-rooms-cache-of-4-to.md); the evidence is the
loading study (indemma-knowledge `studies/loading-1216/README.md`, ranked list `models-ranked.csv` beside it; raw runs
`<storage>/loading-1216/`). Shader pre-compilation is not part of this topic: it belongs to PERF.18's session.

## The user's words (2026-12-16, in order)

1. "Slow loading of the walls is still an immense issue. And sometimes models."
2. "Kits, walls, some of the most used models should be preloaded always. Before we release the game as "ready to be
   played". I think we need this additional "Loading" section, we just totally miss it and struggled later, because we
   keep loading everything on the fly. Study - how much ram we need, which models we should preload, possibly even load
   and create ready static meshes."
3. "I started extra session for shader pre-compilation. You can hand off this topic to the new session. We focus on
   loading, preloading, caching etc. We should be capable of checking out free memory, create a cache, preload,
   construct models. I mean, this last bit with construct, prepare and keep models ready should work well even if
   memory gets swapped out. May be we should just say that we REQUIRE like 4Gb to 8gb for models cache and 4gb to 8Gb
   for constructed rooms cache. Does that make sense?"
4. On the proposal (ADR 0404, this plan, the tickets below): "Sounds good, file tickets (see new methods), start first
   tickets".
5. On the review of the first build: "I said, I want everything to be loaded before we actually let player in. May be
   as expection we will let players in before without shaders, but models should be loaded, i think. So, this is a job
   we do before playing starts." and "Skip the 4Gb, just make sure we always preload all models".

## What the study measured (test machine, one run each, machine loaded)

| Finding | Number |
|---|---|
| Model reads in flight with none finishing on a cold start | 77 files for 7.5 s; alone they read in ~0.3 s |
| Start room: first room geometry / first side wall / last side stand-in, cold | 30.3 / 40.5 / 42.9 s |
| Same, warm shader caches | 12.2 / 12.4 / 13.1 s |
| Far levels built on the main thread a model | 5.7 ms median, 27 ms p95 |
| KitLoad releases in one Bree walk (60 s `HOLD_MSEC`) | 178 |
| Every wall and kit file (50) | ~65 MB RAM + video |
| Every placed model (651) / every model (1,036) | 1.36 GB / 2.29 GB RAM + video |
| `props/meshy-icons/Fornost_Tile.glb`, placed nowhere | 235 MB video |
| The game at start (laptop, 2026-12-10) | ~5.5 GB |

## Topic acceptance

- Every model the world can use is loaded in the Loading step before Play opens and kept for the session, with no size
  limit (ADR 0404 as amended: "Skip the 4Gb, just make sure we always preload all models"); the step's line reports the
  memory the game holds then. Shaders may finish after Play opens; models may not. A read after the step is counted
  (KitLoad `after_ready`) and a normal tour has none.
- The constructed-rooms cache is sized at start between 4 and 8 GB from the free memory (ADR 0404), by one owner
  (`MemoryBudget`); the start line names it, and says when the machine is under the ~14 GB requirement.
- After the Loading step and after any relocation, the start room and the arrival room show zero kit, wall or model
  stand-ins; Play opens only when the start room has none. The `released` count of KitLoad never names a model of the
  models cache.
- On a cold start no model read stays in flight more than 1 s past its own read time, and the start room's first side
  wall comes within 2 s of its first room geometry (walls probe, `first wall` on the tour line).
- No mesh copy (GpuReadback) and no far-level build for a model at run time; the pictures of the same rooms stay the
  same. A model swapped out or evicted costs a file read, never a rebuild.
- A constructed room evicted from RAM or swapped out reloads from the disk level in the user folder and is not rebuilt.
- Unchanged: the shader warm-up's gate (ADR 0242), the low-water eviction (ADR 0244 item 2), KitLoad's stand-ins for
  live edits and files outside the cache, command and transcript priority.
- Forbidden: a hand list of models (the list comes from the release's asset list), raising a ratchet or a timing check
  to pass, a timing assertion in a test (timings are measured, tests guard counts and states), a second cache beside
  KitLoad.
- Failure case to show: a cold start on the laptop where the warm-up runs for minutes still shows walls within 2 s of
  the room, and a model evicted by memory pressure comes back by a read without a far-level build.

## Tickets, in order

| # | Ticket | What |
|---|---|---|
| 1 | FIX.1196 | Model reads stall behind the cold shader warm-up |
| 2 | PERF.127 | Loading models step; every placed model in a never-released models cache sized by ADR 0404 |
| 3 | PERF.128 | Ready meshes from the bake: far LODs, mirrored, boxed and re-looked kit meshes in the packs |
| 4 | PERF.129 | Disk level of the constructed-rooms cache in the user folder |
| 5 | PERF.130 | `first wall` and `walls clear` on each leg of the perf tour |
| 6 | FEAT.651 | Fornost_Tile.glb: shrink or retire (the user's choice) |
| 7 | PERF.131 | The study's probes on the laptop, cold and warm |
| 8 | FIX.1198 | Figures' rig reads off the pool's low lanes too (RigPool to KitLoad's reader) |
| 9 | PERF.137 | Side tiles in reach of the start room built in the Loading step, a relocation's before its view shows |
| 10 | PERF.138 | Far levels, mesh copies and nature pieces built in the Loading step on a worker (stop-gap before PERF.128, ~0.5 GB) |
| 11 | PERF.139 | Procedural props as prefabs: one merged mesh per kind, look, variety and material; no glow, lamp or window mesh per instance |
| 12 | PERF.140 | Timing scopes for the room build ladder's unmeasured ~3.4 s |
| 13 | PERF.141 | A relocation holds the view until the arrival ring is built (with PERF.137; includes the cave store's first open) |
| 14 | PERF.142 | Ring-0 land tiles from the bake; zone map in the Loading step (minimap ticket: see its own row) |
| 15 | PERF.143 | Share materials: 678 made in code against 79 shared kinds |
| 16 | FIX.1225 | Two model files with a space in the name never load, their stand-in stays |

1 and 2 are built together first (one branch). 5 gives the measurement 1 and 2 are judged by; until it lands the
study's `walls.gd` measures. 3 removes the main-thread work and makes "a read, not a rebuild" true for models. 4 does
the same for rooms. 7 replaces the laptop estimates.

Rows 10-16 come from the runtime-built study of 2026-12-17 (indemma-knowledge `studies/loading-1216/runtime-built.md`; the
user: "File all as tickets, go one by one, though start with the minimap!"); the minimap ticket is filed separately and
goes first, then PERF.137 (row 9), then these in order. The study also updates PERF.36 and PERF.129 with its numbers.

## Related tickets

- PERF.2 (fit in memory): ADR 0404 replaces the room cache's size rule; PERF.2's no-swap proof stays.
- PERF.118 (popular models, predicted reads): matters only for files outside the models cache.
- PERF.98 (houses first) and PERF.106 (next place before arrival): unchanged; they order building, not files.
- PERF.105 and PERF.36 (baked wall batches and room tiles): complementary to PERF.128.
- PERF.18 (shader compiles in play): the other session's; FIX.1196 fixes only the model reads' wait.
