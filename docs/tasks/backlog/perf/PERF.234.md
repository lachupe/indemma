---
id: "PERF.234"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce traversal CPU while preserving probe order. Record loop visits, probes, query time and walking frame tails."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "exit_lines_smoke and a reference square traversal comparing actual room lists for radius zero, negative positions, overlaps, empty cells and clipped windows."
deep_check: "ordered near and far queries on the full map, including local frames, changed cells and truncated windows during walking."
---

# PERF.234 — Visit only the perimeter of each RectIndex.near_point ring
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

RectIndex.near_point rejects interiors after walking every square. At radius 15 it visits 6,545 coordinate pairs per storey for 1,089 probes. Try the centre once, then the top row, left and right ends of intermediate rows, then the bottom row. A reusable offset sequence is an alternative. Keep existing cell spans and exact intersection checks.

## Acceptance

- Return identical ordered, deduplicated room IDs across frames, levels and stacked cells. MapWindow limits select the same prefix and ExitLines samples remain identical. No per-room radius tables.
- Reduce traversal CPU while preserving probe order. Record loop visits, probes, query time and walking frame tails.

## Validation

- Fast check with exit_lines_smoke and a reference square traversal comparing actual room lists for radius zero, negative positions, overlaps, empty cells and clipped windows.
- Deeper check with ordered near and far queries on the full map, including local frames, changed cells and truncated windows during walking.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
