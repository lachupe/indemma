---
id: "PERF.283"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Improvement"
track: "Improvement"
verification: {"scenario": "Same rooms, ids, cells and fingerprints from a warm start without reading the seed text; a changed or damaged file is still detected"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "map_seed_smoke, room_table_smoke, room_table_parts_smoke"
deep_check: "bytes read, hash time, index build, peak memory and first lookup on cold and warm starts"
implementers: ["Improvement", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
stage: "handed-over"
branch: "perf/283-packed-map-start"
worktree: "mume3d-perf283"
stage_note: "Partly done: warm load 190 to 115 ms; the start still reads the seed. Needs a bake (8g, 8t by code only)"
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "Improvement", "machine": "archalpha", "worktree": "mume3d-perf283", "branch": "perf/283-packed-map-start", "started": "2026-12-27T20:33:58Z"}
---

# PERF.283 — Avoid redundant seed reads and index rebuilds when loading a valid packed room map
## Goal and scope

On 27 December the user asked “Write all 4 points (or how many?) into tickets and hand them over to the Improvements session.” The user clarified “Improvement, contact via board”. Assigned to Improvement on Arch. Coordinate with laptop performance before reusing or extending walk traces.

MapCatalogue.load_map still reads and hashes source seeds on packed hits. RoomTable.not_of_seed reads manifest sections and hashes map.var. The runtime rebuilds indexes and fallback fingerprints.

## Acceptance

- Avoid redundant seed reads and full row passes for an unchanged verified package.
- Keep ID, server, cell and unnumbered-room fingerprint lookups correct.
- Preserve edits, stale input detection, damaged-file rejection and development fallback.
- Do not rely on equal paths or timestamps alone.

## Validation

Run map_seed_smoke, room_table_smoke and room_table_parts_smoke. Compare bytes read, hash time, index construction, peak memory and first lookup on cold and warm starts. Replace a seed at the same path and verify invalidation.

## Decisions and evidence

Arch audit at e741f3eda2. See storage/topics/crowd-native-1227/prod/room-access.md. PERF.168 delivered the existing packed map. Keep that interface.

## Handoff / resume

Requested for Improvement on Arch, 27 December 2026 CET. First capture the baseline on the same input. No implementation or measured gain yet.

## Improvement topic

Arch handover requested by the user on 27 December. Start with PERF.282 sync JSON and fuzzy lookup counts. The related work covers PERF.283 packed map startup, PERF.284 keyed room features, PERF.285 secret approaches, PERF.286 profile knowledge and PERF.287 row cache contention. Pick up each ticket through the board. Laptop Performance can read new trace counters. Performance neighbours retains PERF.238 prop demand and PERF.280 dressing.
