---
id: "PERF.241"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce worker or changed-view CPU without changed placement. Report candidate counts, loading, movement time, memory and pack bytes."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "place_labels_smoke, place_label_view_smoke and minimap_lines_smoke with priority ties, clipping, crossing markers and special frames."
deep_check: "compare drawn winners and arrows on both maps across zoom, panning, level and profile switches."
---

# PERF.241 — Limit label, entrance and marker work to eligible candidates
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

PlaceLabels.candidates sorts all room IDs for a small service subset. Measure filtering first versus exporting both priority orders and entrance records by seed level and tile. Invalidate with registry, names, flags, space hierarchy, fronts and layout. Compare visible candidate queries in Minimap and padded segment buckets for markers when measured.

## Acceptance

- Restore original rank before collision checks. Keep crossing segments with both ends outside, deduplicate and preserve drawing order. The far map uses world stands. Apply discovery, font metrics and occlusion at runtime.
- Reduce worker or changed-view CPU without changed placement. Report candidate counts, loading, movement time, memory and pack bytes.

## Validation

- Fast check with place_labels_smoke, place_label_view_smoke and minimap_lines_smoke with priority ties, clipping, crossing markers and special frames.
- Deeper check with compare drawn winners and arrows on both maps across zoom, panning, level and profile switches.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
