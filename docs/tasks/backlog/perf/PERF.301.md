---
id: "PERF.301"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Per-case Mobile first-use changes with full replay control and alternate order"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke"
deep_check: "GPU Mobile fixture, unchanged inputs and zero DRAW requests"
review: {"reviewer": "Codex GPT-6 /root/review301", "model": "Codex GPT-6 high", "day": "2026-12-28", "sha": "b9af4e796c71", "verdict": "land", "measured": "Mobile after replay 14 extra specializations in both orders, 13 after all 575. River isolation removed 14 dry but raised wet 412 to 442 and combined 871 to 885. Zero DRAW.", "source": "storage/perf/replay-pace-1228/review301.md", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "handed-over"
branch: "docs/mobile-specializations-1228@b9af4e796c719e36fd22a52f6fb793868555b170"
worktree: "mume3d-specializations-1228"
stage_note: "Measured first-use Mobile counters with full, reversed and wet controls. Text only. Rejected river isolation due to 30 additional wet requests."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-specializations-1228", "branch": "docs/mobile-specializations-1228@b9af4e796c719e36fd22a52f6fb793868555b170", "started": "2026-12-28T12:13:00Z"}
---

# PERF.301 — Attribute the fourteen Mobile specialization requests after replay
## Goal and scope

Request 2026-12-28

> Keep going. Investigate those 14 Mobile specialization requests and see how much faster we can make background replay without slowing down terrain loading. Measure it on the laptop. Build, test, land.
> 
> What is background replay?
> How do you eliminate hidden viewport renders?
> 
> This sounds like very important improvement.

Outcome: distinguish Mobile specializations after the 575-case draw challenge from laptop SURFACE events. PERF.230 covers the laptop replay and terrain timing.
Constraints: ADR 0478, 0536, 0539, 0561. Preserve coverage, no skipped cold inputs or weakened trust.
Fact and owner: start.batch_through, src/runtime/render/compile_wait.gd:through unchanged

## Acceptance

- Identify cases and request class using controlled Mobile Vulkan replay and first-use draws, check order and a full set control.
- Either fix a confirmed replay gap with tests or record why that change would not help.

## Validation

Compare the existing filtered set with the full catalogue and repeated first-use challenges.

## Independent review 2026-12-28 · b9af4e796c71 · Codex GPT-6 /root/review301

- reviewer: Codex GPT-6 /root/review301
- model: Codex GPT-6 high
- day: 2026-12-28
- sha: b9af4e796c71
- verdict: land
- measured: Mobile after replay 14 extra specializations in both orders, 13 after all 575. River isolation removed 14 dry but raised wet 412 to 442 and combined 871 to 885. Zero DRAW.
- source: storage/perf/replay-pace-1228/review301.md
- recorded_by: 01a2b4c5-aa10-7630-bc22-aa529cc8c9ac
