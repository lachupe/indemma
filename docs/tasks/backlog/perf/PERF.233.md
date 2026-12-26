---
id: "PERF.233"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Ground data (Performance)"
verification: {"measurement": "Reduce loading work with unchanged results. Report load.layout separately from load.ground, row inflations, decoded and packed bytes, resident memory and time to Play."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "ground_build_smoke and test_layout_ground.py plus packed comparisons for coincident and fractional rooms, empty levels and concealed roads."
deep_check: "full-map parity by storey, discovery and edit replay, then cold and warm starts with the same profile."
implementers: ["6dcf8b93-6b54-4f01-84b5-ab0b2cac9c99", "Ground data (Performance)"]
stage: "in-progress"
branch: "perf/ground-pack-trial-1226"
worktree: "perf-near-terrain-1226-c3a5f5"
stage_note: "Measure and compare; trial branch, must not land"
assignment: {"session": "6dcf8b93-6b54-4f01-84b5-ab0b2cac9c99", "name": "Ground data (Performance)", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "perf-near-terrain-1226-c3a5f5", "branch": "perf/ground-pack-trial-1226", "started": "2026-12-26T20:20:52Z"}
---

# PERF.233 — Read packed ground columns and ordered storey ranges directly at load
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

RoomRowsFile.open inflates a local 30,432 room, foot and path rows before GroundTable and GroundInput walk them again. Have bake/layout/room_rows.py serve common rank, kind and tint columns, listed rectangles and ordered storey ranges through the typed reader (ADR 0464). Keep road widths, offsets and sensitive snapshots sparse. Coordinate with PERF.84 on lazy MapLayout reads. Reuse existing cell spans and avoid a second dictionary.

## Acceptance

- Every listed and unlisted room retains its ground facts and order. Recompute sensitive offsets on secret changes and keep discovery and settled terrain effects live. No whole-table decode for common fields.
- Reduce loading work with unchanged results. Report load.layout separately from load.ground, row inflations, decoded and packed bytes, resident memory and time to Play.

## Validation

- Fast check with ground_build_smoke and test_layout_ground.py plus packed comparisons for coincident and fractional rooms, empty levels and concealed roads.
- Deeper check with full-map parity by storey, discovery and edit replay, then cold and warm starts with the same profile.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
