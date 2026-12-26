---
id: "PERF.246"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Report candidate and generation costs, frequency, pack bytes, memory and movement tails. Adopt only with a measured gain and unchanged placements."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "cover_plan_smoke, cover_cells_smoke and land_place_discovery_smoke with road edges, changed clearances and reveals."
deep_check: "compare placements and invalidated pairs after generation changes, travel, edits and dial switches."
---

# PERF.246 — Measure static cover candidates and land placement reverse membership
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

CoverPlan samples repeatable field, road and accent data. Compare static candidate masks per cell only after profiling. LandPlace already rebuilds small room-to-pair and miniature maps on generation changes. Time those separately before considering baked reverse spans. Retain the existing tile directory, staged uploads, watchers and FrameCache policy.

## Acceptance

- Preserve deterministic order and edits. Terrain, paint, clearances, discovery, clumps, acceptance, dial, budget and submission stay live. Keep the existing generation path if reverse membership costs too little to justify export.
- Report candidate and generation costs, frequency, pack bytes, memory and movement tails. Adopt only with a measured gain and unchanged placements.

## Validation

- Fast check with cover_plan_smoke, cover_cells_smoke and land_place_discovery_smoke with road edges, changed clearances and reveals.
- Deeper check with compare placements and invalidated pairs after generation changes, travel, edits and dial switches.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
