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
- The textures' memory per tour view stands in the results table (from PERF.21, closed into PERF.47 by Fable's review
  of 2026-12-06).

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
