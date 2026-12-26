---
id: "PERF.242"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce CPU with unchanged zone results. Record loading, raster generation, repeated scout query costs, memory and pack size."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "zones_smoke and zone_scout_smoke with equidistant rooms, an unvisited winner and ambiguous names."
deep_check: "compare full rasters, hover and scout answers after visits, changed rooms, profile switches and unrestricted starts."
---

# PERF.242 — Reuse ordered zone inputs and evaluate an unrestricted zone raster
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

PERF.144 already moved map preparation off the main thread. Profile ZoneController.lay and ZoneMap.add separately. Compare zone bytes in world room order and optionally an unrestricted R8 winner raster. If ZoneScout repeats expensive string matching, compare a zone-to-server lookup preserving exact matching.

## Acceptance

- Preserve box, two-cell reach, zone numbers, first-room ties, reverse rows and hover votes. Discovery must find the nearest visited room with incremental additions. Keep its live distance buffer. Masking the unrestricted winner is insufficient.
- Reduce CPU with unchanged zone results. Record loading, raster generation, repeated scout query costs, memory and pack size.

## Validation

- Fast check with zones_smoke and zone_scout_smoke with equidistant rooms, an unvisited winner and ambiguous names.
- Deeper check with compare full rasters, hover and scout answers after visits, changed rooms, profile switches and unrestricted starts.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
