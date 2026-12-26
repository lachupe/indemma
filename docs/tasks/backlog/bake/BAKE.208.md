---
id: "BAKE.208"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "Performance height reduction"
verification: {"measurement": "Same extrema and rounded metadata, elapsed time below sorting on identical coarse grid"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "Compare extrema and rounding with sorting, including ties and signed zeros"
deep_check: "Compare shipped height grid, manifest and log values, measure extrema time and allocation"
stage: "handed-over"
branch: "perf/208-height-extrema-1226"
worktree: "mume3d-perf208-1226"
stage_note: "Reviewed at 5b8d305a4f52. Next scheduled bake, same outputs expected."
assignment: {"session": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "name": "Performance height reduction", "machine": "archalpha", "worktree": "mume3d-perf208-1226", "branch": "perf/208-height-extrema-1226", "started": "2026-12-26T02:15:04Z"}
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Performance height reduction"]
review: {"reviewer": "review208", "model": "gpt-6.3-astra", "day": "2026-12-26", "sha": "5b8d305a4f52", "verdict": "land", "check": ["test_world_bake.py"], "measured": "3,289,136 shipped heights, median 261.123 ms before to 0.267 ms after, identical endpoints", "source": "<storage>/topics/performance-laptop-1226/review208.md", "topic": {}, "recorded_by": "01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d"}
---

# BAKE.208 — Reduce coarse heights for the world manifest without sorting the whole grid
## Goal and scope

Request in Performance, 2026-12-26, on AGY height calculation: “How does NumPy does it? Anyways, implement. Look for similar application in the slowest bake steps”.
Outcome: replace the full coarse grid sort in bake/world_bake.py with NumPy reductions on the existing float32 conversion. The audit of other stages is separate.
Owner: bake/world_bake.py write_stage publishes extrema from bake/shared/world_io.py derived_coarse. No new fact or writer.
Constraints: bake rules 3.4, 5.3 and 7.5. Preserve source shape and dtype, the existing room_land interface and both rounding policies.

## Acceptance

- Match the old stable sorted endpoints including tied signed zero on finite height grids. Keep log and metadata values identical.
- Avoid sorting and avoid creating a second full Python list. Benchmark the same actual grid before and after.

## Validation

Run tests/test_world_bake.py including synthetic equivalence and compare the shipped grid. Measure conversion and extrema separately. No trial bake. Verify generated outputs in the coordinator package.

## Decisions and evidence

The AGY review identified sorting to find two values. See docs/plan/performance-track.md for the isolated timing.

## Handoff / resume

Next action: implement and review the measurement.

## Implementation and bake handover, 2026-12-26

perf/208-height-extrema-1226 @ 5b8d305a4f52 changes bake/world_bake.py and tests/test_world_bake.py. Step 5 retains the existing float32 conversion. Seven-run median for the 3,289,136-point height.bin grid is 261.123 ms sorting and 0.267 ms reducing. Incremental traced peak 39,469,448 B and 245 B. No file content should change. Same endpoints including zero ties, same room inputs, rounded metadata and log values. No reader, schema or input changes. Bake steps 5, 7, 7c and 7s wake once on code change (historical total 967 s, no warm estimate), otherwise the same work stays kept. Batch with the next scheduled bake. Check same-input output bytes and elapsed time on the package, no trial run. See <storage>/topics/performance-laptop-1226/height-implementation.md, height-parity.txt and review208.md.

## Independent review 2026-12-26 · 5b8d305a4f52 · review208

- reviewer: review208
- model: gpt-6.3-astra
- day: 2026-12-26
- sha: 5b8d305a4f52
- verdict: land
- check: test_world_bake.py
- measured: 3,289,136 shipped heights, median 261.123 ms before to 0.267 ms after, identical endpoints
- source: <storage>/topics/performance-laptop-1226/review208.md
- recorded_by: 01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d
