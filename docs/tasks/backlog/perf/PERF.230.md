---
id: "PERF.230"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Every replay interval attributed once, signed graphics versus tiles finish difference reported, replay shorter with no room, first-frame, peak-memory or coverage regression."}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke and deterministic simulated frame, contention and timeout traces"
deep_check: "Match initial caches, room and tile settings on repeated Mobile starts. Report exclusive stage times and time to usable ring zero."
review: {"reviewer": "Codex GPT-6 /root/review230", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "ebfeca045059", "verdict": "land", "check": ["no_early_open_smoke"], "measured": "Intel Mobile replay-1403 A vs B note recovery, 571 to 446 tail draws, 143.831 to 138.241 s. Tiles finish 310.668 to 287.958 s. Same 5 held, zero misses and DRAW. New stamp accepted on next launch. Gate 6/6 and 12 Python modules.", "source": "storage/perf/replay-pace-1228/review230.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "handed-over"
branch: "perf/replay-note-1228@ebfeca0450593329127148dfdc38398c7de931aa"
worktree: "mume3d-replay-note-1228"
stage_note: "Only redundant note grouping, timing and opt-in test close. 125 fewer draws. Performance evidence replay-1403. Depends on PERF.299. No bake."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-replay-note-1228", "branch": "perf/replay-note-1228@ebfeca0450593329127148dfdc38398c7de931aa", "started": "2026-12-28T13:44:46Z"}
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

## Note 2026-12-28

Current Intel Mobile matched repeat on ed06893ce5 in storage/topics/laptop-1228/run-0306/warm_rounds/godot.log: 487.4 MiB read, 0 shader cache misses, 448 cases after 127 shared, 1726 device-wide pipeline requests. 125.9 s after the view, 26.2 s paused, marker 0.5 s, quiet 3.4 s. PERF.295 saves one intermediate tick at matched grouping, 105 to 110 ticks in these three traces. Full timed paired startup after this patch remains open.

## Note 2026-12-28

PERF.299 on f3fd6bb4b2 has controller handoff 8f8fc72e7e34. On a copied cache with zero shader misses, skipping warm replay moved 1,140 surface plus 443 specialization requests to first use on Mobile, 1,224 plus 970 on Forward+. Matched 575-case synthetic route on RTX 5070 Ti. Keep unique draws. Device-wide tail delta 1,726 in all three Intel Mobile runs includes 133–141 requests before the first mesh bind. 14 Mobile specializations after the controlled first replay in both continuous and on-demand arms remain to attribute. Still needs the full room, frame and tile timeline. See storage/perf/replay-1228/results.md.

## Note 2026-12-28

Laptop 2026-12-28, A ef36c52485 against 6cd430b908 (overlap), A B B A: replay 143.7, 137.7 s against 150.3, 155.6 s; settled 325, 291 against 351, 323 s. No gain shown; another app disturbed both B runs. Open: no start wrote warm_up_stamp.json, given to the shader lead. storage/topics/laptop-1228/RESULTS.md

## Note 2026-12-28

Laptop follow-up 2026-12-28, b728ae8b30, ebfeca0450: tail 571 to 446 on a note, stamp written at a normal close, next start matches. Open: the matching start settles at 285 s against 205-212 s on 6bd69ee953 (one start, cause not placed); the close blocks 8-19 s while the pipeline cache is saved. storage/topics/laptop-1228/RESULTS.md

## Independent review 2026-12-28 · ebfeca045059 · Codex GPT-6 /root/review230

- reviewer: Codex GPT-6 /root/review230
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: ebfeca045059
- verdict: land
- check: no_early_open_smoke
- measured: Intel Mobile replay-1403 A vs B note recovery, 571 to 446 tail draws, 143.831 to 138.241 s. Tiles finish 310.668 to 287.958 s. Same 5 held, zero misses and DRAW. New stamp accepted on next launch. Gate 6/6 and 12 Python modules.
- source: storage/perf/replay-pace-1228/review230.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
