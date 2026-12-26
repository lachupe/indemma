---
id: "BAKE.223"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Report duplicate counts, corridor time, whole step CPU and memory. Adopt only with identical outputs and measurable benefit."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "test_city_ring.py and test_side_pieces.py with repeated corridors, cross-run contacts, towers and near-threshold exemptions."
deep_check: "compare course hits, sample points and packed side bytes across clean, resumed and locally edited town inputs."
---

# BAKE.223 — Reduce repeated course corridor tests for town walls in step 7s
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

In bake/side_pieces/city_ring.py measure duplicate corridor identities and time spent checking each piece against concatenated run lists. Try stable deduplication by identity and grouping piece arrays for way_clear.corridor_hits. Keep the whole course in scope. This differs from side_frames.rests line interval work.

## Acceptance

- Preserve neighbouring-run and tower contacts, exemptions, the 0.05 threshold and exact ground samples. An isolated run can miss a corridor from an adjacent run. Preserve dependency reads and output order.
- Report duplicate counts, corridor time, whole step CPU and memory. Adopt only with identical outputs and measurable benefit.

## Validation

- Fast check with test_city_ring.py and test_side_pieces.py with repeated corridors, cross-run contacts, towers and near-threshold exemptions.
- Deeper check with compare course hits, sample points and packed side bytes across clean, resumed and locally edited town inputs.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
