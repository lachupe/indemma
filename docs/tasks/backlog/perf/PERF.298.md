---
id: "PERF.298"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "Intel Mobile paired cold and warm runs with peak memory and DRAW counts"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "no_early_open_smoke, shader_warmup_smoke, warmup_default_smoke"
deep_check: "Inspect laptop timing, quiet barriers and memory after short waits"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "Shaders track"]
stage: "in-progress"
branch: "perf/cold-mobile-1228"
worktree: "mume3d-cold-mobile-1228"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-cold-mobile-1228", "branch": "perf/cold-mobile-1228", "started": "2026-12-28T03:03:46Z"}
---

# PERF.298 — Enable measured two-round waits between Intel Mobile cold shader batches
## Goal and scope

Request: “Keep going. Find out why we lose cache reuse on startup and how much we can save there. And investigate that 13.6% cave rock regression. Build, test, land.” Then “I am off to sleep, make decisions yourself. Push this topic” (2026-12-28). Performance handed over the cold wait trial after its laptop pair.
Outcome: Enable measured pacing for light held batches on Intel Mobile. Leave the stamp, final proof and other devices alone.
Depends on: PERF.229
Constraints: ADR 0478 item 10 and 0561 item 4 revised by 0576 only for pacing.

Fact and owner: start.batch_through, src/runtime/render/compile_wait.gd:through

## Acceptance

- Hidden Intel Mobile uses two rounds between light cold batches. Other modes keep existing waits.
- Stuck second round times out without success. Running work remains protected. Preserve full barriers, note rules and unreadable-clock fallback.
- Record paired startup and memory evidence with limits.

## Validation

Laptop trial and deterministic startup tests.
