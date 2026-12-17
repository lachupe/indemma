# 0316 — The Graphics presets carry the room cache's ceiling; the Laptop preset's is lower
Status: accepted, revised in part by 0404 (the ceilings under 4 GB (Minimum, Laptop))
Date: 2026-12-10   Decided by: the user via the coordinator
Tags: memory, perf, streaming   Tickets: PERF.2, PERF.81, PERF.84

## The user's words
> "what about a perf ticket to peoperly size the room cache and avoid swapping out? This helped a lot back when i manually turned it on."

On the coordinator's proposal "one memory track, PERF.81 + PERF.84 + PERF.2 together ... 3. Give the laptop preset its own
cache limit, sized from the RAM left over. 4. Prove "no swap" with a laptop tour.", 2026-12-10: "Mmmm, ok, do it".

## Context
The room cache's budget (ADR 0244) is the least of the ceiling (8 GB, `INDEMMA_ROOM_BUDGET_GB`), the game's share of the
RAM less what the rest of the game holds, half of what is available, and the low-water bound. On the edit machine (30.5 GB
RAM, integrated GPU sharing it) the game holds about 10.5 GB beside its rooms, so the share gives the cache 4.8 GB, and the
machine had 7.8 GB in swap on 2026-12-10. The user once set `INDEMMA_ROOM_BUDGET_GB=4` by hand there and it helped.

## Decision
Each Graphics preset has a `cache_max` row, written by `GraphicsSettings.store_preset()` to `[indemma] memory/cache_max_mb`
of the renderer file, the setting `MemoryBudget` already reads as what may only lower the ceiling: Minimum 2048 MB, Laptop
3072 MB, Balanced and Full 0 (no lowering). No new switch: `MemoryBudget` stays the one reader, the presets the writer of
the setting. A file without the row still reads as its preset.

## Why
The share follows the machine; a fixed ceiling on the weak presets keeps the game and its cache under half of the RAM on
the edit machine (10.5 + 3 GB of 30.5) with room left for its other programs, below the 4 GB the user found helped.

## Consequences
Picking Laptop (or Minimum) lowers the cache at once (the setting is set live; `MapWindow` reads the budget every 5 s).
Whether the game still swaps on the edit machine is proved by a laptop tour (PERF.2). The share and the other rules of
ADR 0244 are unchanged.

## Sources
PERF.2, PERF.81, PERF.84; `src/runtime/world/memory_budget.gd`, `src/runtime/render/graphics_settings.gd`;
`<storage>/perf/memory-1210/NOTES.md`.
