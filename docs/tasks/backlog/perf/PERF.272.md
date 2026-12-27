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
review: {"reviewer": "Claude Opus 5.6 session 4492b088-f378-4e3f-8bd1-b79620a59a45", "model": "Claude Opus 5.6 high", "day": "2026-12-27", "sha": "03856c0dde79", "verdict": "land", "check": ["shader_warmup_smoke"], "measured": "33 of 33 makeable samples visible for exactly two draw ticks each, one intentional skip, one undrawn tick. 221 checks passed, landing gate 7/7 uncached and 23 Python modules.", "source": "storage/perf/replay-draw-1227/correction.md and storage/rented/results/perf-replay-draw-1227-1227-172115-39971/gate/tests/shared-0.txt.1798391681807793270.log", "topic": {}, "recorded_by": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"}
implementers: ["01a2b4c5-aa10-7630-bc22-aa529cc8c9ac"]
stage: "handed-over"
branch: "perf/replay-draw-1227@03856c0dde79f1ec8d2cb1936fc2c79831afad6c"
worktree: "mume3d-replay-draw-1227"
stage_note: "Trusted background samples hide after restored draw. Rented landing gate 7/7 uncached, 23 Python modules. 33/33 shown twice. Contains perf/sky-reuse-1227. Verify store on integration checkout during Arch freeze."
assignment: {"session": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "name": "01a2b4c5-aa10-7630-bc22-aa529cc8c9ac", "machine": "archalpha", "worktree": "mume3d-replay-draw-1227", "branch": "perf/replay-draw-1227@03856c0dde79f1ec8d2cb1936fc2c79831afad6c", "started": "2026-12-27T16:30:53Z"}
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
Commit: 03856c0dde79f1ec8d2cb1936fc2c79831afad6c, perf/replay-draw-1227
Implemented: trusted background samples hide after the restored draw. No change to proof or selection.
Validation: 33/33 drawable samples shown for two ticks each across a simulated draw pause. One missing fixture explicitly skipped. 221 checks in shader_warmup_smoke. Rented landing gate 7/7 uncached, 23 Python modules. Evidence and limits in storage/perf/replay-draw-1227/results.md.
Next action: coordinator landing after nb3.
Blockers / unverified: first-view freeze belongs to Performance. No laptop speed claim.
