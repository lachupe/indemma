# 0244 — The room cache's budget is what is left of the game's share, not a share of its own
Status: accepted, revised in part by 0404 (item 1's room cache size)
Date: 2026-12-04   Decided by: the user (decision D5 of FIX.821's plan, asked in the Release build session)
Tags: memory, perf, streaming   Tickets: PERF.2, FIX.821

## The user's words
D5 ("Shall the 50 % budget cover the whole game (base + kept rooms) instead of the room cache alone, with a small floor
of rooms when the base alone is over it?"), 2026-12-04: "Yes (Recommended)". The brief adds: the game's own swap counts
as low water; the 8 GB ceiling for kept rooms stays.

## Context
The room cache's budget was half the RAM for the cache alone, planned on top of a game base of about 11 GB at the start
window: "cache: 5.6 GB (half of the 11.1 GB available ...)". On 2026-12-03 the game held 6.4 GB in swap minutes before a
stall and crash with a "7.1 GB" budget: MemAvailable counts neither the game's swapped pages nor its own size
(FIX.818, FIX.821 P6, PERF.2).

## Decision
1. The share (a percent of the RAM, 50 % by default) covers the whole game: the kept rooms may take the share less what
   the game holds beside them (resident + swapped, `ProcessMemory`), never under a floor of FLOOR_ROOMS rooms
   (`MemoryBudget.plan()`, the one owner). The ceiling (8 GB), half of what is available and the low-water bound still
   apply after it.
2. The game's own pages in swap over the low-water mark make the plan "low" only while the RAM available is also short
   (under twice the mark): swap is not given back when RAM comes free, so alone it would drop every room for the rest
   of the session (amended before landing, after the FIX.821 round 1 review). "The game beside its rooms" is the game
   less the most its rooms held this session: freed rooms do not lower the resident size, so the budget grows back.
   Linux only in effect: where /proc is missing (Windows, macOS) the game's size is unknown and the old plan applies.
3. A share set in megabytes by hand stays the cache's own.
4. The start's line says it: "cache: X GB (the game's share, 50 % of N GB RAM, of which the game holds Y GB beside its
   rooms; ...)".

## Why
Not recorded beyond the question: the budget must keep the machine out of swap in play (PERF.2's 10 s frames on the
laptop at 4.6 GB + 4.5 GB in swap).

## Consequences
- Refines the 50 % rule of the room budget (docs/current/world-streaming.md, "The memory budget").
- The laptop's own tour (PERF.2's acceptance) is still to run.

## Sources
PERF.2, FIX.821, FIX.818; <storage>/fix821/WORKER-PLAN.md (P6, S5); src/runtime/world/memory_budget.gd (plan).
