---
id: "PERF.230"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Every replay interval attributed once, signed graphics versus tiles finish difference reported, replay shorter with no room, first-frame, peak-memory or coverage regression."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke and deterministic simulated frame, contention and timeout traces"
deep_check: "Match initial caches, room and tile settings on repeated Mobile starts. Report exclusive stage times and time to usable ring zero."
---

# PERF.230 — Account for and shorten cached shader replay without delaying nearby rooms

## Goal and scope

User on 2026-12-26 · “Ok, go ahead. Write down exact implementation details. Spread the tickets amongst claude sessions. You control, they implement”. Shader lead controls integration. Intended session · Shader Performance Implementation after first-frame attribution. Queued pending preceding evidence and file ownership.

Depends on: PERF.226, PERF.228, PERF.229

**4. Shorten cached replay without slowing rooms.** One Claude session after batches 1–3 on shader_warmup.gd:1567–1604,1689–1708,1877–1905. On four stamp matches, graphics lasted 273–328 s while tiles ran concurrently. Quiet was only 0.4–7.6 s. Of 96–101 batches, 90–99 were at minimum size. Pauses accounted for 74–102 s. Graphics ended 7–29 s after tiles. The unaccounted interval needs measurement. No promise of minutes off startup.

- First partition elapsed time exclusively into pumping, binding, showing, markers, deliberate pause and waiting for the next eligible frame. Record tile load concurrently. Trace must leave overlap policy identical to production. Test whether whole-frame cost from unrelated work suppresses batch size. Only on trusted replay, budget by measured warm work and remaining frame headroom. Keep backpressure under load and prioritise first-use general keys. No skipping the tail or suppressing stale-stamp checks. A/B the same cache and room sequence, compare time to ring zero, visible stutters, graphics end minus tile end, total startup and peak memory. Reject an earlier finish bought by later rooms. Keep 0539 unchanged.

## Acceptance

- Every replay interval attributed once, signed graphics versus tiles finish difference reported, replay shorter with no room, first-frame, peak-memory or coverage regression.
- Preserve the launcher, connection and graphics rules in ADRs 0478, 0536 and 0539. Missing measurements stay unknown.

## Validation

Fast check · shader_warmup_smoke and deterministic simulated frame, contention and timeout traces

Deep check · Match initial caches, room and tile settings on repeated Mobile starts. Report exclusive stage times and time to usable ring zero.

## Decisions and evidence

[Shader implementation order](../../../plan/shader-track.md#implementation-order--2026-12-26). Performance board 36b7e34ddc42 and 95b681834b07. These are implementation instructions and baselines, not a result.
