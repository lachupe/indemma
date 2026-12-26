---
id: "BAKE.221"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce whole-step CPU without byte changes. Report lookup, batch, full step and local edit times and peak worker memory."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "test_side_chunks.py for empty and dense tiles, boundary hits, tied openings, float32 equality and neighbour removal."
deep_check: "byte comparisons of every stamp, row and packed file on cold, unchanged, resumed and locally edited inputs including a missing neighbour becoming present."
---

# BAKE.221 — Reuse ordered banks and openings and batch nearest distances in step 8c
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

In bake/side_chunks/table.py and rows.py compare ordered bank and opening row indices per loaded tile shared by stamp, make_banks and line_facts. Process courses only on the current tile. Batch nearest distances in bounded float32 arrays. Isolated replay medians were 342 to 37 CPU ms for banks including construction and 898 to 39 CPU ms for nonempty distances. These exclude packing. BAKE.218 covers a different step.

## Acceptance

- Preserve frame, storey, dy/dx and row order, five-unit bank reach, empty positive infinity, eligibility, arithmetic and quantization. Keep 3×3 dependencies including absent neighbours, deletions and stamps. No extra runtime format.
- Reduce whole-step CPU without byte changes. Report lookup, batch, full step and local edit times and peak worker memory.

## Validation

- Fast check with test_side_chunks.py for empty and dense tiles, boundary hits, tied openings, float32 equality and neighbour removal.
- Deeper check with byte comparisons of every stamp, row and packed file on cold, unchanged, resumed and locally edited inputs including a missing neighbour becoming present.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
