---
id: "PERF.2"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.330"]
owner: "Performance"
review: {"reviewer": "indemma-reviewer-ae8f3e6301d53fe91", "day": "2026-12-25", "sha": "b28c097084e2", "verdict": "land", "check": ["heap_return_smoke"], "remaining": "Slice only, ticket stays open: laptop start must show MB given back and the pause (heap_return in startup.jsonl); what fills the rest of the 12 GB is still open", "source": "storage/topics/memory-1225/review-heap-back.md", "topic": {}, "recorded_by": "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40"}
implementers: ["Performance", "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40", "indemma-fixer-a6e8c880876475d8c"]
stage: "handed-over"
branch: "perf/2-heap-back-1225@b28c097084e21422a8bb85af9c2abbabfda4adb0"
worktree: "mume3d-heapback"
stage_note: "Heap-return slice only; ticket stays open for the laptop numbers"
assignment: {"session": "bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40", "name": "Performance", "machine": "archalpha", "worktree": "mume3d-heapback", "branch": "perf/2-heap-back-1225@b28c097084e21422a8bb85af9c2abbabfda4adb0", "started": "2026-12-25T18:38:40Z"}
---

# PERF.2 — the game fits the machine's memory and never swaps (room buffer from free RAM)
Depends on: PERF.1 (the load test tour)
## Goal and scope

On the ThinkPad 2026-11-20 the game had 4.6 GB in RAM and 4.5 GB in swap; tasks were stalled on the disk ~75 % of the time (/proc/pressure/io), the worst frame 10 s on page-ins. The room buffer ceiling is 8 GB (INDEMMA_ROOM_BUDGET_GB). Size it from the free memory and keep the whole game under a budget.

## Acceptance

- No swap-in by the game during the tour on the ThinkPad.
- The buffer ceiling follows available memory; the laptop preset sets a lower one.
- The textures' memory per tour view stands in the results table (from PERF.21, closed into PERF.47 by Fable's review
  of 2026-12-06).

## Validation

the load test tour (PERF yardstick, PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

- The user, 2026-12-10, on the coordinator's proposal "Proposal: one memory track, PERF.81 + PERF.84 + PERF.2 together, on one Opus
  worker, about 1–1.5 days. 1. Measure where the 5.9 GB sits. 2. Read the layout by key. 3. Give the laptop preset its own cache limit,
  sized from the RAM left over. 4. Prove "no swap" with a laptop tour.": "Mmmm, ok, do it". Earlier: "what about a perf ticket to
  peoperly size the room cache and avoid swapping out? This helped a lot back when i manually turned it on."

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

### Slice 2026-12-10 (memory track, branch perf/81-layout-by-key): the presets carry the room cache's ceiling (ADR 0316)

Implemented: each Graphics preset has a `cache_max` row (MB), written by GraphicsSettings.store_preset() to `[indemma]
memory/cache_max_mb`, the setting MemoryBudget already reads as what may only lower the ceiling: Minimum 2048, Laptop 3072,
Balanced and Full 0 (no lowering); Auto forgets it (START_KEYS); a file without the row still reads as its preset. No new switch;
MemoryBudget stays the one reader (fact memory.room_budget, words updated; tests/launcher_graphics_smoke.gd and
graphics_settings_smoke.gd hold it). The perf tour's `--preset=laptop` writes the row too, so a laptop tour on this branch runs
with it. MemoryBudget's comments deleted (the why is in docs/current/world-streaming.md "The memory budget" and ADR 0244/0316).
Sizing: the edit machine has 30.5 GB RAM (not 16), the game holds ~10.5 GB beside its rooms there (its budget line), so the share
gives the cache 4.8 GB today; the user's hand ceiling of 4 GB helped; 3 GB keeps game and cache near 13.5 GB.
Finding: on the laptop the game's rss settles at 10.7 GB of which Godot counts 3.7; malloc_trim(0) once settled gave back 4.06 GB
(`<storage>/perf/2-memory/NOTES.md`, 2026-12-06). That freed-but-kept heap is the largest cut left and it also inflates `own`, so
the share shrinks the cache for heap nobody uses. Not in the tree yet.
Finding: round D2 (2026-12-10) shows swap used 7885 MB before and after the tour, unchanged: old pages, not the game paging. The
proof reads swap-in (pswpin of /proc/vmstat) and the game's VmSwap.
Validation: launcher_graphics_smoke, graphics_settings_smoke, start_ladder_smoke, frame_cache_smoke, scripts_compile_smoke.
Next action: the laptop tour order below (the coordinator posts it), then malloc_trim once the start settles (native, glibc).
Laptop order: see `<storage>/perf/memory-1210/NOTES.md` section 4 and the hand-over.

## Current work 2026-12-15

The startup budget merged in `d46b1dad68` and the layout slice in `08b2228942`. Continue with measured heap and cache costs on the memory track. Check the older `perf/2-memory` changes against current code before reusing them.

## Branch review 2026-12-16

Branch origin/perf/2-memory (reviewed 2026-12-16): every bake pool sized by one rule: (MemAvailable - PLAYER_RESERVE_GB) / the step's measured worker peak (kept in <git common dir>/bake-pools/peaks.json), in piece_runner.workers_for(); tools/machine.sh, planes_faces_stage and cave_shell/step callers; tests/test_piece_runner.py; ticket text (4 small commits). Main has only the cave shell's local version (bake/cave_shell/step.py:114-120) and bake/shared/piece_runner.py only logs worker peak. Left: rebase by hand onto bake/shared/piece_runner.py (5 conflicts: cave_shell/step.py, PERF.2.md, machine.sh, planes_faces_stage.py, piece_runner.py), check against the bake conversion first (steps now run as recipe pieces); worth landing for the memory kills of 12-03 and 12-05; about half a day.

## Loading topic 2026-12-16 (ADR 0404)

The user decided on 2026-12-16 that the game requires a models cache and a constructed-rooms cache of 4-8 GB each,
sized from free memory at start (ADR 0404, plan `docs/plan/loading-track.md`). That revises in part ADR 0244 (the room
cache's size) and ADR 0316 (the preset ceilings under 4 GB). This ticket's no-swap proof on the edit machine stays; the
sizing itself is built in PERF.127 (models cache and both sizes) and PERF.129 (the rooms cache's disk level).

## Refresh 2026-12-22

Landed since the handoff: the bake's pools sized from free memory, 50914e645a (2026-12-16) and 8e3853a32a (2026-12-19). For the game the step is now ADR 0453 (packed world store): PERF.167, 168 and 169. Left here: the proof on the laptop that the game does not swap.

## Independent review

Reviewer: a fresh reviewer, 2026-12-19. Handed over at 8e3853a32a; the message names no separate SHA for the review. Verdict: PASS (LAND). Original: status board, message 3b08b9f29a9c, from agy-perf-1219.

## Memory on the laptop, read 2026-12-25

Build 220527f020, 30.3 GB of RAM. Standing in Bree the game holds rss + swap 12.5 GB, Godot's own count is 6.9 GB, graphics memory 4.0 GB (shared with RAM; the overlap with rss is not known). At the start's end rss is 9.8-10.4 GB against 6.0 GB counted. Entering Bree (23:45 UTC, 12-24) added about 0.5 GB and pushed over 1 GB to swap; a worst frame of 2.5 s waited on the disk. A second squeeze at 00:08 UTC pushed 6.5 GB of the game out with its size unchanged, so another process asked for memory. 2026-12-06: malloc_trim(0) once settled gave back 4.06 GB of 10.7. Logs: <storage>/topics/shaders-1221/laptop-compiles-1225. The folder <storage>/perf, cited by older notes here, was deleted on the user's order on 2026-12-25.

## Independent review 2026-12-25 · b28c097084e2 · indemma-reviewer-ae8f3e6301d53fe91

- reviewer: indemma-reviewer-ae8f3e6301d53fe91
- day: 2026-12-25
- sha: b28c097084e2
- verdict: land
- check: heap_return_smoke
- remaining: Slice only, ticket stays open: laptop start must show MB given back and the pause (heap_return in startup.jsonl); what fills the rest of the 12 GB is still open
- source: storage/topics/memory-1225/review-heap-back.md
- recorded_by: bf7ef7b4-52fd-55ff-9c0e-b1ce70bfeb40
