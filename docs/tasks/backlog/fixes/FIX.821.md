---
id: "FIX.821"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.821 — The game takes 13.9 GB at the character select (no rooms cached), swapping a 30 GB machine
## Goal and scope

Seen 2026-12-03 00:40-00:55 on the test machine: the user's game (main 932113188, built-in core, character select,
shaders compiling 59 %) held 7.4 GB in RAM and 6.4 GB in swap, 13.9 GB in all, beside a landing package and tests; the
machine swapped (IO pressure 68 %) and the game stalled, then crashed (FIX.818). Its log says the room cache's budget
was 4.4-7.1 GB, "it shrank, 0 frames evicted": at the character select the cache held nothing, so the 13.9 GB is the
game's base footprint (the map, the shader compile, the world kept built behind the logo screen), far over the 3.5-5.6
GB a full-map Godot took before. The coordinator: "That's a real problem for players". Measure where it goes (Godot's
own memory monitors: static, objects, resources, video; a heap profile), at the start window and at the character
select, then cut it.

## Acceptance

- The game's base footprint at the character select stays under 6 GB on the test machine's map; a check warns on rise.

## Validation

A smoke for the rule, and the user's look online.

Named checks: a new test: base_footprint_smoke.gd (to be written by the fix: the game's memory at the character select stays under the footprint limit and the check warns on a rise).

## Decisions and evidence

- Crash log and the session's lines: <storage>/crash-1203/godot-0053.log (main 932113188, 2026-12-03 00:53).

- 2026-12-03, the coordinator from Fable's crash analysis: measure first, then try MALLOC_ARENA_MAX=2 or malloc_trim, a
  smaller shader warm-up, and no world built behind the character select.

- 2026-12-04, measured (Forward+, NVIDIA, off-screen, the nazgum-faine map of 30035 rooms, main 2215f2b77; notes,
  probe and logs: <storage>/fix821/): 11.1 GB RSS at the start window and the same at the profile list (the character
  select adds nothing); Godot's MEMORY_STATIC counts 3.8 GB of it, the rest is the main heap (6.9 GB), thread arenas
  (2.4 GB) and middling blocks. The whole world is built behind the start window (rooms round the body, terrain,
  horizon, lights; 10.8k nodes). By variant: warm-up off 8.0 GB (the warm-up costs ~3.0 GB and holds the world back:
  in at 23 s instead of 135 s); warm-up alone, no map, 5.0 GB before a shader compiles; MALLOC_ARENA_MAX=2 only -0.2 GB;
  the map data alone ~1.3 GB; the engine before the world scene 1.66 GB. The user's own game (7.7 h): 1.7 GB in RAM +
  10.8 GB in swap, peak 11.9 GB, nearly all never touched again.
- Where to cut, largest first: (1) no world built before Play or MUME's "playing" (~5 GB; the map data may still load
  ahead); (2) the warm-up with tiny placeholder textures, its materials freed once compiled (~3 GB, and the world in
  sooner); (3) leaner map data (1.3 GB, long); (4) the engine's 0.66 GB of preloads; (5) MALLOC_ARENA_MAX=2 (~0.2 GB).
  (1)+(2) estimated 3.5-4 GB at the character select, untried. Next measure: heaptrack of the warm-up-only case (driver
  or Godot's texture upload?).

## Answer 2026-12-04

Asked whether the world should stop being built behind the start window (~5 GB), the user: "Why does it save 5GB? We
actually want the world to be built and ready, so that when the user clicks play, evetything is ready". The world stays
built behind the start window. So the cut is in what the built world and the warm-up cost, not in when the world is
built: the 5 GB the built world holds (rooms round the body, terrain, horizon, lights, their materials and GPU uploads)
and the ~3 GB of the shader compile, most of it outside Godot's own count (main heap 6.9 GB, thread arenas 2.4 GB).
Next: (1) the warm-up twice with one shader cache (a first-start cost only?); (2) malloc_trim(0) on a settled run (freed
but held?); (3) a heap profile of the built world (heaptrack) to name its holders. The acceptance (< 6 GB at the
character select) is to be checked against the world built.

- 2026-12-04, Fable's plan (<storage>/fix821/WORKER-PLAN.md): ADR 0209's online Play gate ("online Play waits until
  the world can run", the "Preparing the world" state) was not found in src (`grep "Preparing the world" src` is empty).
  S1 only exposes ShaderWarmup.done(); whether the gate is built here or under its own ticket is the worker's question to
  the user. The user's answers D1, D2, D5 (yes) are in the plan's last section; the work moved to a worker on the test
  machine.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: measure at start and at the character select (a headless run with the monitors logged); list the big holders
Blockers / unverified: none

## Answer 2026-12-04 (the Play gate)

Asked whether ADR 0209's online Play gate (never built: nothing in src waits) is built here or under its own ticket,
the user chose "Build it in FIX.821". It becomes a slice after S1, on S1's hook `ShaderWarmup.done()`: online Play waits
until the world is built and the warm-up, tail included, is done; offline never waits (ADR 0209, ADR 0242).

### Slice 0 (W0, 2026-12-04, branch fix/821-memory-instrument)

The instrument: `ProcessMemory.read()` (src/runtime/core/process_memory.gd: resident, swapped, peak from the process's
status file; -1 without one) is the one reader of the game's own footprint (facts row `start.memory`). Every
`startup.jsonl` line carries `rss_mb`, `swap_mb`, `static_mb`, `video_mb`; the settled line prints "Start-up memory: X GB
(Godot's own Y, outside it Z, video V)" and a warning (never a failure) over half the RAM. `tools/startup_memory_probe.gd`
(the measurement probe, `--trim-flag=FILE` for M2b, the five pipeline counters per sample); `tools/long_frames_probe.gd`
reads through ProcessMemory and ends with a MEM line. Plan and measurements: <storage>/fix821/ (WORKER-PLAN.md, NOTES.md).
The player's record (read only): 199 kinds, 112 of them `code:` ids, which is most of the "130 could not be made".
Next: M-batch 1 (the coordinator's slot after the O1 bake), then S1 (FEAT.422, branch feat/422-warm-stamp).

### Round 1 (2026-12-04, branch fix/821-start-round1: W0 + S1 + Play gate + S2 + S5, one gate)

The user asked to build several slices before one test round ("tests and bake runs are expensive").
- S1 (FEAT.422, ADR 0242): `ShaderWarmup.warm_by()` and the stamp `user://warm_up_stamp.json`; a matching start holds
  neither the load nor the first view, every kind in the tail; a tail that grows the shader cache deletes the stamp.
  The time rules (`COLD_MS_EACH`, `FIRM_COLD_MS_EACH`) left ShaderWarmup (facts row `start.warm_verdict`, ratchet 0).
- Play gate (ADR 0209 item 3, the user's "Build it in FIX.821"): `MapContext.world_ready()` (map loaded, no start run
  in progress, `ShaderWarmup.done()`); the character select's Play is off and says "Preparing the world · N %"
  meanwhile, and nothing plays a character then (facts row `start.play_ready`). Offline never waits. Not covered: a
  login MMapper itself puts in the game.
- S2 (PERF.18, ADR 0243): only the shipped kinds hold a first start (`held_and_later()`); twins, then the record newest
  first, after the view; no `code:` ids recorded; an unmakeable recorded kind is forgotten. The cap (D2's newest 64)
  waits for M3.
- S5 (PERF.2, ADR 0244): `MemoryBudget.plan()` takes the game's own footprint; the 50 % share covers the whole game,
  floor FLOOR_ROOMS; own swap over the low-water mark is low water.
Unverified until M-batch 1 and the `s1` runs: the world ready in ~25 s on a stamped start, the memory figures.

## Answer 2026-12-04 16:5x (Play waits; a small progress bar) and P2 found
The user, relayed by the coordinator: "I'd like to do the following - allow to log in after shaders are compiled, do
the warm-up with small visual progress bar." Recorded in ADR 0242 items 5-6: Play keeps waiting for the whole pass; the
start's one-line bar counts the tail too.

P2 (the ~150 ms a pipeline with nothing compiled): not the pipeline cache. A driver bench on the test machine
(<storage>/fix821/vkbench) loads the player's 164 MB cache and times the size query Godot makes after every pipeline:
0 ms; a full save 10 ms. The cost is the pass's own wait: after each batch's marker, WorkerClock.compiled() wants 1.5 s
with no worker thread in a long run, whatever compiled; batches sit at 4 kinds (a bind frame of ~4 x 4.4 pipelines
from the caches is over 100 ms). The round-1 counters showed it in the gate's own smoke ("quiet 6.0 s" of a 6.2 s set).
Fix (branch fix/821-pacing, ADR 0242 item 7): a start proven warm waits on WorkerClock.through() (every thread broke
off once since the marker) instead. To measure: M-batch 1's s1 runs, the tail's "quiet" before and after.

M-batch 1 so far (<storage>/fix821/NOTES.md): warm start world ready 28-31 s (was 63-192 s); online Play 117-209 s on
round 1, 93 s with through() (s1p #1). Left in the warm tail: 52 batches of 4 kinds, each a marker (~0.24 s) and the
quiet check (~0.37 s): ADR 0242 item 8 overlaps them (one marker after the last batch). The 3 s1 runs, 1 s1p run done;
s1p #2, m2a, m2b, m3, m3all wait for a slot.


### 2026-12-04 23:4x: Play waits for compiling, not for the warm-up
The user, asked how a typed `play NAME` should wait: "I thought we said we allow users to click on play during warm up. compiling
is another story". Online Play now opens once the world is prepared and `ShaderWarmup.holds_play()` is false (a start not proven warm
holds it while its pass compiles; a warm start never). ADR 0242 item 9 replaces item 5. A typed `play NAME` needs no hold: on a warm
start nothing is to wait for.

## Current work 2026-12-15

Round one merged in `d46b1dad68`. Measure character selection with the world ready for Play and check the 6 GB target and regression warning with the memory track.

## Superseded 2026-12-17 (old bugs batch 16)

The acceptance ("the game's base footprint at the character select stays under 6 GB") is replaced by the user's later
decision, ADR 0404 (2026-12-16, amended the same day): "Skip the 4Gb, just make sure we always preload all models";
the models cache has no size limit and every model the world can use is loaded before Play; the constructed-rooms cache
is 4-8 GB; the minimum requirement is about 14 GB of RAM (4 + 4 + ~5.5 GB). A 6 GB ceiling at the character select
contradicts that, so it is not measured here. What stays of this record is done or owned elsewhere:
- Round 1 (W0 instrument `ProcessMemory`, every start-up line's memory and the over-half-the-RAM warning, S1 stamp,
  Play gate, S2, S5) merged in d46b1dad68; the pacing fixes in fe9b359b11, c52d845beb, 18b3f099f0.
- "Never swaps, fits the machine": PERF.2 (its Loading topic note of 2026-12-16 is under ADR 0404); the caches and the
  Loading step: PERF.127, PERF.129; their sizes: MemoryBudget (fact `memory.room_budget`).
No measurement run (a full-map Godot of ~11 GB was not needed to decide this).

## Audit 2026-12-21

malloc_trim(0) on a settled Forward+ start (M2b) gave back 0.14 GB; the main arena had 9,443 MB in use and 374 MB free. The heap is held, not fragmented. Start memory now 12.1 GB (RSS 9.2, swap 2.9). Evidence: <storage>/perf/audit-1221/REPORT.md.
