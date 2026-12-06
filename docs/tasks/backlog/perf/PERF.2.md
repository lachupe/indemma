---
id: "PERF.2"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.330"]
owner: "Coordinator"
stage: "gate"
branch: "fix/821-start-round1"
---

# PERF.2 — the game fits the machine's memory and never swaps (room buffer from free RAM)
Depends on: PERF.1 (the load test tour)
## Goal and scope

On the ThinkPad 2026-11-20 the game had 4.6 GB in RAM and 4.5 GB in swap; tasks were stalled on the disk ~75 % of the time (/proc/pressure/io), the worst frame 10 s on page-ins. The room buffer ceiling is 8 GB (INDEMMA_ROOM_BUDGET_GB). Size it from the free memory and keep the whole game under a budget.

## Acceptance

- No swap-in by the game during the tour on the ThinkPad.
- The buffer ceiling follows available memory; the laptop preset sets a lower one.

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

Assigned 2026-12-06 to Coordinator, with a Fable advisory review before implementation and after. The user, 2026-12-06 (verbatim): "I want the following tickets to be tackled: perf 14, perf 11, perf 3, perf 10, perf 2, and in the end perf 50 / release train should take: perf 18 perf 24 / bake reshaping takes: perf 15, perf 38 and perf 37 / Do a fable advisory review before implementation and after"


storage/perf/laptop-2026-11-20-late.md (pressure, swap, vmstat). swappiness 60 is the user's machine setting, not the game's.
Filed from the performance draft of 2026-11-21 (the user's list, in the user's order, and the additions); to refine, with a
Fable adviser where a design call stops it.

The user, 2026-11-21: "memory budget - yes. This singlehandedly improve stutter on laptop".

## Later findings (2026-11-21)

/tmp is RAM-backed (tmpfs): 3 GB of it held another Claude session's files. A root process s1-agent had 3.7 h of CPU and
the disk stayed ~27 % busy with the game idle; its share is not measured. Lowering swappiness (60 -> 10) is the user's
machine setting; INDEMMA_ROOM_BUDGET_GB=4 a quick try on the laptop.

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. 
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

### 2026-12-06: memory by owner; slice 1 (the bake's pools) on perf/2-memory

The user, 2026-12-06: "Focus on PERF.2 - especially for laptop, bake settings and tests".
Notes and runs: `<storage>/perf/2-memory/NOTES.md` (probe mem_probe.gd, run_probe.sh; LD_PRELOAD malloc_trim probe in trim/).

Start-up on arch, laptop preset, Forward+: rss 7.8 GB = Godot's own 3.8 + outside 4.0 (video 0.85). Headless the outside
is 1.9 GB: the GPU driver and the renderer's host side hold ~2 GB (633 pipelines), the rest is freed-but-kept heap
(malloc_trim(0) once settled gave back 0.68 GB) and native allocations. Godot's own, by owner: the edge table 721 MB
(EdgeWays._baked: 75,374 edges as EdgeWay objects over the parsed dicts; the same edges are 68 MB as bytes), the scene
854 MB (1,389 headless: the dummy renderer keeps every mesh and image), map rooms 341, overlay ~230, terrain surface ~127,
static caches ~110, engine and scripts ~1.6 GB. Reading edges.var parses 1,029 MB to keep the edges and doors: the
"edges" start-up step alone is rss +2.25 GB; "sides" (40 of the JSON's 94 MB) and the other sections are never read.

Slice 1 (bake): every bake pool is sized by one rule, piece_runner.workers_for(): MemAvailable less PLAYER_RESERVE_GB over
the most the step's worker was ever measured to take (<git common dir>/bake-pools/peaks.json, with godot_slot's margin). Before: side pieces'
workers charged 400 MB, measured ~1.1 GB PSS, 14 workers + parent = 17.5 GB in stage 2 (package nb1206r); the planes
tiles and ctx.pmap had no memory rule.

Next (after feat/baked-layout lands; it deletes EdgeWays, BakedEdges.take() reads the table): records decoded on demand
from per-edge bytes (-0.6 GB), the game's twin of the edge table without the sections it never reads (no 0.45 GB parse
garbage), then malloc_trim once settled (a native call; -0.68 GB rss). Tests: the room budget is not the cause
(ground_model_smoke peaked 11.6 GB with INDEMMA_ROOM_BUDGET_GB=1); still to attribute.
