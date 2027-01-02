---
id: "PERF.244"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Reduce crowded-view CPU. Report projected counts, pair checks, frame tails and temporary memory including sparse-view overhead."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "label_kinds_smoke with tied ranks, touching margins, overlapping buckets and successive lifts."
deep_check: "compare placed text and hidden winners frame by frame across sparse and crowded views, motion, resizing and zoom."
---

# PERF.244 — Limit live text collision checks in crowded moving views
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

LabelKinds already skips settled views. Profile projected word placement while moving through crowds. Compare a temporary screen grid over previous winners against the current box scan, accounting for indexing cost.

## Acceptance

- Match exact winner rank, two-pixel margin and lift order. Avoid duplicate tests for multi-cell boxes and keep settled views idle. Projection and picking stay live.
- Reduce crowded-view CPU. Report projected counts, pair checks, frame tails and temporary memory including sparse-view overhead.

## Validation

- Fast check with label_kinds_smoke with tied ranks, touching margins, overlapping buckets and successive lifts.
- Deeper check with compare placed text and hidden winners frame by frame across sparse and crowded views, motion, resizing and zoom.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.

## Runtime CPU audit 2027-01-02

Cross-link with PERF.324 (docs/plan/runtime-cpu-track.md): PERF.324 handles stationary SteadyLabel/Nameplate sleeping, per-frame camera-plane caching in LabelKinds.world_per_pixel (eliminating 150-400x Transform3D.affine_inverse() per frame), and caching unscaled glyph string dimensions per label, keeping PERF.244 scoped cleanly to moving-view spatial box overlap indexing.
