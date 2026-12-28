---
id: "PERF.231"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Compare inherited and fresh application cache sizes and restart times with proof of equivalent coverage. No automatic purge or migration."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Fixture proves inherited and empty runs use separate application cache roots and never modify the original"
deep_check: "Two launches per condition, identical build, device, route, settings and controlled driver cache. Record acceptance, file growth, misses, copy time, memory and replay."
review: {"reviewer": "Codex GPT-6 /root/retention", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "0c5febb8384c", "verdict": "land", "measured": "0.4.3 to 0.5.0 Mobile held 92.745 to 28.622 s, 73 to 25 misses, 575/575 matching IDs. Both restarts matched 450 cases, 0 misses. +19.9 MiB retained. Five runs.", "source": "storage/perf/replay-1228/review231.md, results.md and docs/perf/cache-retention-2026-12-28.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "handed-over"
branch: "docs/retention-1228@0c5febb8384cb514f7813399ffa71858313200ba"
worktree: "mume3d-retention-docs-1228"
stage_note: "Independent LAND. Compared five launches across two tags and matched input digests. Documentation only."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-retention-docs-1228", "branch": "docs/retention-1228@0c5febb8384cb514f7813399ffa71858313200ba", "started": "2026-12-28T09:33:44Z"}
---

# PERF.231 — Measure retained Vulkan pipeline cache cost across updates in isolated copies

## Goal and scope

User on 2026-12-26 · “Ok, go ahead. Write down exact implementation details. Spread the tickets amongst claude sessions. You control, they implement”. Shader lead controls integration. Intended session · Performance Claude after cache persistence. Queued pending preceding evidence and file ownership.

Depends on: PERF.225, PERF.226

**Cache growth experiment after 1 and 5.** One measurement session, no player-cache deletion. Compare isolated inherited and empty application caches on identical driver, settings, map and route with controlled driver-cache state. Record size, restart acceptance, misses, memory, copy time and replay cost over two launches. Vulkan's opaque payload offers no supported per-entry deletion. Godot 4.7.2 rendering_device_driver_vulkan.cpp:5269–5364 loads the whole compatible payload without pruning. Growth from 180 to 476 MB alone cannot identify stale bytes. Only propose reversible generation rotation if the controlled gain pays for rebuilding and temporary disk use. No automatic purge or player-visible rebuild without a decision.

## Acceptance

- Compare inherited and fresh application cache sizes and restart times with proof of equivalent coverage. No automatic purge or migration.
- Preserve the launcher, connection and graphics rules in ADRs 0478, 0536 and 0539. Missing measurements stay unknown.

## Validation

Fast check · Fixture proves inherited and empty runs use separate application cache roots and never modify the original

Deep check · Two launches per condition, identical build, device, route, settings and controlled driver cache. Record acceptance, file growth, misses, copy time, memory and replay.

## Decisions and evidence

[Shader implementation order](../../../plan/shader-track.md#implementation-order--2026-12-26). Performance board 36b7e34ddc42 and 95b681834b07. These are implementation instructions and baselines, not a result.

## Note 2026-12-28

Shader lead 2026-12-28. Additional isolated Godot 4.7.2 Mobile control at 2c4d3ebbb9. Same 82 shaders, each fresh process copies the same 116 shader files, driver disk cache off, 3 no PSO vs 3 restored 45.9 MiB. All 6 zero shader misses. Median process elapsed 66.048 vs 22.059 s, CPU 92.852 vs 19.020 s. Existing savings, not comparable to the complete laptop or old-cache-growth experiment. storage/perf/cache-cave-1228/results.md

## Independent review 2026-12-28 · 0c5febb8384c · Codex GPT-6 /root/retention

- reviewer: Codex GPT-6 /root/retention
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: 0c5febb8384c
- verdict: land
- measured: 0.4.3 to 0.5.0 Mobile held 92.745 to 28.622 s, 73 to 25 misses, 575/575 matching IDs. Both restarts matched 450 cases, 0 misses. +19.9 MiB retained. Five runs.
- source: storage/perf/replay-1228/review231.md, results.md and docs/perf/cache-retention-2026-12-28.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
