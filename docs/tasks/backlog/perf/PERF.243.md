---
id: "PERF.243"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce measured frame CPU with identical visible sets. Report visited cells, node updates, lamp work, memory and frame tails."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "far_ring_smoke and lighting_smoke with touching bounds, duplicate memberships, new nodes and lamp transitions."
deep_check: "compare all visible instances and lamp states during movement, teleport, zoom, bias and day changes."
---

# PERF.243 — Update only changed live far cells and measure lamp group scans
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

DrawReach already indexes far nodes into 32-unit cells. Measure far.bias first. Evaluate FarField.lay over changed window boundaries, deduplicating by instance ID. Profile MapLighting separately and consider a live active set only if group scans are significant. Leave moving entities and projected mesh picking live.

## Acceptance

- Keep inclusive boundary contact and multi-cell visibility, new attachments, jumps and removals. Preserve full bias and global zoom updates. Keep fading, daylight, carried and whole-place lamps correct.
- Reduce measured frame CPU with identical visible sets. Report visited cells, node updates, lamp work, memory and frame tails.

## Validation

- Fast check with far_ring_smoke and lighting_smoke with touching bounds, duplicate memberships, new nodes and lamp transitions.
- Deeper check with compare all visible instances and lamp states during movement, teleport, zoom, bias and day changes.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
