---
id: "PERF.299"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Offscreen replay update frames and requests with equivalent coverage"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke"
deep_check: "Compare real Mobile and Forward+ replays and a first-use challenge against the same catalogue."
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "in-progress"
branch: "perf/replay-1228"
worktree: "mume3d-replay-1228"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-replay-1228", "branch": "perf/replay-1228", "started": "2026-12-28T08:29:54Z"}
---

# PERF.299 — Stop idle background warm-up renders and share verified layouts on update replay
## Goal and scope

Request from the user on 28 December 2026

> Keep going. Do we really need to replay all 1726 pipelines if we have zero shader cache misses? See how much of that background replay we can eliminate. And measure cache retention across releases. Build, test, land.

> We had 1200 something pipelines, then we apparently reduced all of that a lot, but now its 1726?

Outcome: Drop idle warm viewport work and reuse tested layout groups for trusted kinds on an update. Measure the risk of skipping coverage on first use. PERF.231 covers release retention. PERF.230 retains the wider scheduling and room comparison.
Constraints: ADR 0478, 0536, 0539, 0561 and 0576. Keep compile waits, note recovery, cold draw coverage and stale checks.
Fact and owner: start.batch_through, src/runtime/render/compile_wait.gd:through unchanged.

## Acceptance

- Render the trusted offscreen viewport on demand, including restored opacity on Forward+. Keep first-use coverage. Confirm counts on the same input IDs.
- Coalesce only trusted update draws with verified equivalent layouts. Preserve individual proofs, interruptions, changed kinds, other drivers and the final wait.
- Explain request counts separately from layouts and actual cache misses.

## Validation

Godot draws with request counters, simulated update and warm startup.
