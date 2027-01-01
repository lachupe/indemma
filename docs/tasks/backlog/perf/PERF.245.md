---
id: "PERF.245"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"measurement": "Reduce scan CPU with identical sound output. Record update frequency, candidate counts, registry maintenance, memory and frame time."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "point_sounds_smoke with moving sources, blocked doors, removal and relocation."
deep_check: "compare active emitters and gains during periodic and immediate updates, map replacement and repeated room changes."
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/245-sound-steps-0101"
worktree: "mume3d-far-inputs"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-far-inputs", "branch": "perf/245-sound-steps-0101", "started": "2027-01-01T12:16:42Z"}
---

# PERF.245 — Track marked sound nodes by room while preserving graph hearing
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

PointSounds scans marked nodes every half second and on room or map changes. Measure a live room-to-node registry for marked sources. Reuse keyed written sources and preserve RoomHearing traversal.

## Acceptance

- Preserve two graph rings and door effects including physically close disconnected rooms. Handle spawn, movement, destruction and map changes without stale or duplicate sources. Keep hearing and known routes topology-based.
- Reduce scan CPU with identical sound output. Record update frequency, candidate counts, registry maintenance, memory and frame time.

## Validation

- Fast check with point_sounds_smoke with moving sources, blocked doors, removal and relocation.
- Deeper check with compare active emitters and gains during periodic and immediate updates, map replacement and repeated room changes.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.

## Note 2026-12-27

Asked by Performance neighbours (board 04ea3df86599): when profiling, time loop starts, available/resource checks and hearing traversal apart. Beds or points took 4 ms or more on 10 of 33 online steps (Blue Mountains halls, 1fc9736c61); in frame 17612 beds took 16.53 ms with only 3.66 ms of the frame's work blocked. Breakdown in docs/plan/performance-track.md, Online room entry review 2026-12-27.
