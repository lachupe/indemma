---
id: "PERF.2"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: ["FEAT.330"]
owner: "unassigned"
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

### Slice 2026-12-16 (branch perf/2-pool-sizing-1216): every bake pool sized by one memory rule

Re-done from origin/perf/2-memory on today's tree. One owner: `bake/shared/pool_size.py` workers_for() (a runner module, bake/folders.json
`runner`: it decides no output, a pool gives the same bytes for any count). Every pool asks it: piece_runner's imap, as_done,
start/compute and in_order (also when the caller passes a count), the planes tiles, the cave shell. Deleted: the cave shell's own
MemAvailable rule and the planes tiles' plain BAKE_JOBS read; piece_runner's STEP_MB moved to pool_size as the floors.
The coordinator's rule after an independent review (2026-12-16): never more workers than the old rules, and at normal memory (25 GB free,
an empty ledger) exactly as many; fix the cause, not a blanket reserve. So godot_slot.sh's ledger is the one record of memory promises
for both sides: a sized pool writes its promise there (pool.PID.N: workers times charge, bake/shared/slot_charge.py promise(), removed when
it ends), godot_slot's admit counts the pools' owed growth (their promise less their workers' private memory) beside the Godots', and
workers_for() counts both. Rule: processes wanted (BAKE_PIECE_WORKERS, else BAKE_JOBS), capped by (MemAvailable less the pool's old reserve,
3 GB, the cave shell GODOT_SLOT_GB, less the ledger's owed growth) over the step's charge: its old charge (STEP_MB, the cave shell 1 GB,
else 1000 MB; the planes tiles, uncapped before, 1700 MB, the largest old step charge, as an estimate) or its measured peak with 15 %
where larger. A test run (a process under python -m unittest or pytest, or one it started) promises only into a ledger
GODOT_SLOT_DIR names, never the real one. A worker's peak is its high-water mark of its own pages (private now + VmHWM - VmRSS). Peaks are read and kept only in the
record a release bake names (bake/release.sh: BAKE_POOL_PEAKS=<git common dir>/bake-pools/worker-peaks.json); tests, trials and single
steps size by the floors. tools/worktree_setup.sh deletes the old record bake-pools/peaks.json (test names and tiny peaks in it).
godot_slot.sh writes a charge through a temp file and rename; slot_charge never sweeps an unreadable charge younger than a minute.
Bake output: unchanged by design (worker counts only); the batch bake compares with the previous release.
Next action: the next release bake fills worker-peaks.json; read its "worker peak" lines against the charges.

## Loading topic 2026-12-16 (ADR 0404)

The user decided on 2026-12-16 that the game requires a models cache and a constructed-rooms cache of 4-8 GB each,
sized from free memory at start (ADR 0404, plan `docs/plan/loading-track.md`). That revises in part ADR 0244 (the room
cache's size) and ADR 0316 (the preset ceilings under 4 GB). This ticket's no-swap proof on the edit machine stays; the
sizing itself is built in PERF.127 (models cache and both sizes) and PERF.129 (the rooms cache's disk level).
