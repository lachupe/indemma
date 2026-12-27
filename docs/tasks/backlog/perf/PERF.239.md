---
id: "PERF.239"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance neighbours"
verification: {"measurement": "Reduce preparation CPU. Report scan, sort, batch visits, first useful wave, loading time, peak memory and added bytes separately."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "room_tiles_smoke with sparse slots, multiple families, ties and empty batches."
deep_check: "full-map queue and geometry batch parity across starts, kits and edited tiles. Check both room and side bounds after transforming frame and storey coordinates."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance neighbours"]
stage: "in-progress"
branch: "perf/native-room-1227@4284761f1e"
worktree: "mume3d-native-prod-1227"
stage_note: "Combined native room branch. Linked parity passed. Combined gate follows second bake per coordinator 4637637075f6."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance neighbours", "machine": "archalpha", "worktree": "mume3d-native-prod-1227", "branch": "perf/native-room-1227@4284761f1e", "started": "2026-12-27T11:23:45Z"}
---

# PERF.239 — Reduce room tile regrouping, repeated sort decoding and ground batch scans
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

RoomFill.start regroups 29,864 local rows and decodes tile tuples in comparisons. Try decoding distances once per tile for the actual start. Compare the single scan with tile-to-row ranges and family masks from bake/tiles/pack.py. Separately test transient slot ranges in RoomSink.from_tile for already contiguous batches. Keep global room ID search and avoid a new file for batch lookup.

## Acceptance

- Retain exact login order, zero or multiple batches per room, overlay validation, tree kit and dial selection. Keep the one-pass grouping if cheaper. Treat wall facts and resource creation as separate costs.
- Reduce preparation CPU. Report scan, sort, batch visits, first useful wave, loading time, peak memory and added bytes separately.

## Validation

- Fast check with room_tiles_smoke with sparse slots, multiple families, ties and empty batches.
- Deeper check with full-map queue and geometry batch parity across starts, kits and edited tiles. Check both room and side bounds after transforming frame and storey coordinates.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.
