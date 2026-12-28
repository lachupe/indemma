---
id: "PERF.287"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Improvement"
track: "Improvement"
verification: {"measurement": "Compare baseline and candidate on the same recorded inputs, preserving room and discovery results"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "world_rows_smoke and room_tiles_smoke"
deep_check: "startup, repeated visits and concurrent same-row and distinct-row reads, before against after"
implementers: ["Improvement", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
stage: "in-progress"
branch: "perf/287-row-cache"
worktree: "mume3d-perf287"
stage_note: "world_rows.gd and baked_rooms.gd are Godot bake inputs: a fix here is bake work and does not hold 0.5.0. Measure first, after the nb4 freeze."
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "Improvement", "machine": "archalpha", "worktree": "mume3d-perf287", "branch": "perf/287-row-cache", "started": "2026-12-28T01:06:57Z"}
---

# PERF.287 — Measure and reduce repeated room row decoding and cache churn
## Goal and scope

On 27 December the user asked “Write all 4 points (or how many?) into tickets and hand them over to the Improvements session.” The user clarified “Improvement, contact via board”. Assigned to Improvement on Arch. Coordinate with laptop performance before reusing or extending walk traces.

BakedRooms keeps 4,096 decoded rows. WorldRows checks the cache under a lock, decodes misses outside the lock and evicts by insertion age. Concurrent requests can duplicate work and full passes displace frequently used records.

## Acceptance

- Count hits, evictions, duplicate in-flight decodes, bytes and lock wait by caller.
- Reduce redundant work where measured, testing scan bypass or coalescing misses without serializing unrelated readers.
- Preserve immutability, replacement and cache limits.

## Validation

Run world_rows_smoke and room_tiles_smoke. Replay startup, repeated visits and concurrent same-row and distinct-row access. Compare results, startup time, p95 and p99 movement and retained memory. Keep the simpler policy if changes do not pay for themselves.

## Decisions and evidence

Arch audit at e741f3eda2. See storage/topics/crowd-native-1227/prod/room-access.md. Coordinate with PERF.238 prop demand and PERF.280 dressing, already implemented on perf/prep-1227. Do not duplicate those changes.

## Handoff / resume

Requested for Improvement on Arch, 27 December 2026 CET. First capture the baseline on the same input. No implementation or measured gain yet.

## Improvement topic

Arch handover requested by the user on 27 December. Start with PERF.282 sync JSON and fuzzy lookup counts. The related work covers PERF.283 packed map startup, PERF.284 keyed room features, PERF.285 secret approaches, PERF.286 profile knowledge and PERF.287 row cache contention. Pick up each ticket through the board. Laptop Performance can read new trace counters. Performance neighbours retains PERF.238 prop demand and PERF.280 dressing.

## Note 2026-12-28

Counted on main 6bd69ee953 (storage/topics/room-data-1227/287.md): in play no repeated room decodes. While loading 71 % of 103,288 room decodes are repeats, 6.3 s summed over threads. Coalescing not worth it (0.7 %). Next: keep all rows while loading, compare loading time and peak memory.

## Note 2026-12-28

Measured, no change. Keeping every row removes the repeats (73,231 -> 3) but loading without the shader set stays 20.9 against 21.3 s and peak memory rises 10,072 -> 10,955 MB (one pair, busy machine). In play there are no repeats at all. Evidence: storage/topics/room-data-1227/287.md.
