---
id: "PERF.240"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce measured CPU with equal results. Report each query cost, frequency, start time, packed bytes and memory."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "local_spaces_smoke and spaces_index_smoke with lifted and stacked houses, hidden ways and missing cells."
deep_check: "compare complete house relations, horizon batches and menu hits before and after ownership and discovery changes."
---

# PERF.240 — Reuse static house reach and ordered space footprints
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

HouseReach.read_ahead rebuilds homes, sights, hearing, indoor ways and reverse membership. After measuring the effect of PERF.232 on adjacency, compare static ordered ranges from the building plan. Profile MapHorizon child scans and RectIndex.spaces_at separately. Consider ordered frame and storey spans with relative footprint cells for the horizon and a frame-local XY lookup for frequent menu queries only.

## Acceptance

- Invalidate on final owners, crowns, plots, classes, ways, layout and fronts. Preserve two-hop order, bands, lifts, exact heights and spaces without footprint cells. Apply mapped, drawn, secret, fog, outside, origin and current storey tests live.
- Reduce measured CPU with equal results. Report each query cost, frequency, start time, packed bytes and memory.

## Validation

- Fast check with local_spaces_smoke and spaces_index_smoke with lifted and stacked houses, hidden ways and missing cells.
- Deeper check with compare complete house relations, horizon batches and menu hits before and after ownership and discovery changes.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
