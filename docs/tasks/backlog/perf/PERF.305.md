---
id: "PERF.305"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Preserve coverage and first use while reducing wall time without slowing terrain"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke timing sequence"
deep_check: "Stamped Mobile A/B, same catalogue and terrain route"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "in-progress"
branch: "perf/replay-feedback-1229"
worktree: "mume3d-replay-feedback-1229"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-replay-feedback-1229", "branch": "perf/replay-feedback-1229", "started": "2026-12-28T23:31:47Z"}
---

# PERF.305 — Use the confirmed shader replay frame for slowdown feedback across batches
## Goal and scope

User on 2026-12-29 “continue” following “Keep going. Investigate those 14 Mobile specialization requests and see how much faster we can make background replay without slowing down terrain loading. Measure it on the laptop. Build, test, land.”

The matching Mobile replay took 170.138 s, with 48.085 s of deliberate pause. A reveal that empties its batch leaves the feedback pending across a bind and both draw waits. Test consuming feedback when its draw is confirmed. Keep the cold path, pause formula, coverage, compiler checks, cache evidence and online gates unchanged under ADR 0478, 0536, 0539, 0561 and 0576. The start.batch_through owner CompileWait.through stays unchanged.

## Acceptance

- A slow confirmed reveal pauses immediately even across a batch transition. A later slow bind cannot masquerade as a slow reveal. An undrawn tick never consumes the feedback.
- Verify identical replay coverage, zero misses and no extra first-use DRAW on matched Mobile starts. Accept a speed change only if terrain and usable rooms do not get slower.

## Validation

Run shader_warmup_smoke and no_early_open_smoke. Compare repeated cached Mobile launches with one stamp, catalogue, route and settings. Report stalls, memory, graphics versus terrain and total startup.

## Note 2026-12-29

2026-12-29 user on laptop window: “I’ll give Performance a time separately”. Performance has reviewed A acb377a72b, B 8c1f232cc0. Gate 6/6, 287 shader assertions, 12 Python modules. Hold landing for stamped comparison.
