---
id: "PERF.285"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "Improvement"
track: "Improvement"
verification: {"scenario": "Incremental approaches equal a full rebuild after reveals, repeats, removals and profile switches"}
topic_plan: "docs/plan/performance-track.md"
fast_check: "discovery_smoke, discovery_city_edges_smoke, far_ground_secrets_smoke"
deep_check: "incremental against full rebuild on the real map, with duration and faces visited"
stage: "handed-over"
branch: "perf/285-secret-approaches"
worktree: "mume3d-perf285"
stage_note: "Reviewed LAND at 99be3c5ad0, gate passed"
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "Improvement", "machine": "archalpha", "worktree": "mume3d-perf285", "branch": "perf/285-secret-approaches", "started": "2026-12-27T19:34:39Z"}
implementers: ["Improvement", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
review: {"reviewer": "review-285, a fresh read-only Opus agent", "day": "2026-12-27", "sha": "99be3c5ad0d6", "verdict": "land", "check": ["house_approaches_smoke"], "measured": "one reveal, median 18.7 ms before, 0.008 ms after", "source": "<storage>/topics/room-data-1227/review-285.md (agent started by the building session Improvement, clean context, wrote no code)", "topic": {}, "recorded_by": "f4f9633d-52e8-5090-b45b-3bb6686d665e"}
---

# PERF.285 — Update only affected building approaches when secret exits are discovered
## Goal and scope

On 27 December the user asked “Write all 4 points (or how many?) into tickets and hand them over to the Improvements session.” The user clarified “Improvement, contact via board”. Assigned to Improvement on Arch. Coordinate with laptop performance before reusing or extending walk traces.

MapWindow.refresh_discovery_now drops the affected scope. BuildingIndex recomputes ground approaches across all building sockets and secret sides on a reveal.

## Acceptance

- Index approach contributors by recipient room.
- Recompute affected rooms from all contributors, including opposite sides, neighbours and disappearing entries.
- Preserve ADR 0504 concealment.
- Retain full refresh for layout or profile changes.

## Validation

Run discovery_smoke, discovery_city_edges_smoke and far_ground_secrets_smoke. Compare incremental and full results after one reveal, coalesced reveals, repeats, removals and profile switches. Measure duration, faces visited and changed rooms.

## Decisions and evidence

Arch audit at e741f3eda2. See storage/topics/crowd-native-1227/prod/indirect.md. Coordinate with PERF.222 wall preparation and PERF.237 side links.

## Handoff / resume

Requested for Improvement on Arch, 27 December 2026 CET. First capture the baseline on the same input. No implementation or measured gain yet.

## Improvement topic

Arch handover requested by the user on 27 December. Start with PERF.282 sync JSON and fuzzy lookup counts. The related work covers PERF.283 packed map startup, PERF.284 keyed room features, PERF.285 secret approaches, PERF.286 profile knowledge and PERF.287 row cache contention. Pick up each ticket through the board. Laptop Performance can read new trace counters. Performance neighbours retains PERF.238 prop demand and PERF.280 dressing.

## Independent review 2026-12-27 · 99be3c5ad0d6 · review-285, a fresh read-only Opus agent

- reviewer: review-285, a fresh read-only Opus agent
- day: 2026-12-27
- sha: 99be3c5ad0d6
- verdict: land
- check: house_approaches_smoke
- measured: one reveal, median 18.7 ms before, 0.008 ms after
- source: <storage>/topics/room-data-1227/review-285.md (agent started by the building session Improvement, clean context, wrote no code)
- recorded_by: f4f9633d-52e8-5090-b45b-3bb6686d665e
