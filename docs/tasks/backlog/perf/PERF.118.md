---
id: "PERF.118"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-16"
---

# PERF.118 — Reuse locally popular models and predict reads along the next exits

## Goal and scope

The user on 2026-12-15 said “Ok, go as you planned, update the track first.”
See the [approved order](../../../plan/room-build-track.md#runtime-streaming). Use KitWarmer for bounded predictive reads and KitLoad for delivery. Preserve kit.read_order, the existing cache budget and immediate arrival precedence. Keep whole-place preload in PERF.106.

## Acceptance

Learn reusable hot models locally, prioritize likely exits, invalidate stale choices on pack or location change and cap speculative work. Record cache hits and misses. Avoid logging player text. Keep ADR 0364 command and text priority and the existing bake contract.

## Validation

Test normal demand against speculative work, repeated visits, changes of direction, invalidation and memory limits. Compare cold and return arrivals. Run the quick gate. Verify Bree at local:117089 and on entry by walking.

## Decisions and evidence

The reused-cache Bree observation reached the first lamp sooner. Shader and file caches both differed. Measure model reuse separately. See `<storage>/perf/bree-arch-1215/RESULTS.md`.

## Handoff / resume

On 2026-12-15 KitWarmer gained bounded route prediction and per-area ranking within the kit sweep.
Immediate rooms and waiting buildings keep precedence. Play pressure and low memory pause
background starts. KitLoad records real returns, misses and pending callback ages. RoomLadder
counts visible replacements ready to draw. See [trace fields](../../../current/performance.md#reading-the-play-trace).
The warmer checks cover changing routes, pressure, priority, score limits and invalidation.
The loader checks count repeated misses. Return timing, on-foot Bree and live play remain open.

## Current work 2026-12-15

Model read-ahead merged in `36ab3d552e`. Check live demand, repeated reads and model latency on the Bree walk and return with Performance.

### Closed 2026-12-16
The user, 2026-12-16: "Close all perf tickets, no images really possible." Landed and waiting for verification; closed on that word.

## Loading topic 2026-12-16

Partly superseded by PERF.127 (ADR 0404): every placed model is loaded at start into a models cache that never releases
it, so the hot list and the read-ahead matter only for files outside that cache (named pieces, live edits). Evidence:
the loading study (indemma-knowledge `studies/loading-1216/`).
