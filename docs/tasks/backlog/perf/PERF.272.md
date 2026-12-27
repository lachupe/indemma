---
id: "PERF.272"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"
verification: {"measurement": "All selected trusted samples visible for two draws each"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "shader_warmup_smoke"
deep_check: "Landing gate and measured sample visibility"
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "in-progress"
branch: "perf/replay-draw-1227"
worktree: "mume3d-replay-draw-1227"
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-replay-draw-1227", "branch": "perf/replay-draw-1227", "started": "2026-12-27T16:18:33Z"}
---

# PERF.272 — Stop redrawing completed warm-up geometry during trusted shader replay
## Goal and scope

Request: User 2026-12-27 “Keep going. Do we really need to replay all 1524 pipelines every time? Can we simplify that too? And look for the next most expensive shaders. Build, test, land.”
Outcome: Limit repeat offscreen work during a trusted tail. Preserve selection, stamp proof, and pacing.
Depends on: PERF.262, PERF.263 and FIX.2050 in the previous handover.
Constraints: ADR 0478, 0536, 0539, 0561. Keep both the first draw and restored opacity draw.
Fact and owner: start.held_kinds, ShaderWarmup.pick in src/runtime/render/shader_warmup.gd.

## Acceptance

- Show every selected kind. Retire trusted background samples after two confirmed draws.
- Cold and plain passes retain existing fade and save behavior.

## Validation

shader_warmup_smoke checks per-piece lifetime with a controlled draw clock. Landing gate for affected checks.

## Decisions and evidence

The laptop repeat recorded 514 shown cases and 1524 renderer requests including cache hits. Keep case coverage.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: base 73460477fd
Implemented: pending
Validation: pending
Next action: measure trusted draws
Blockers / unverified: laptop timing
