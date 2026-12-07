---
id: "FIX.948"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "bd424d3c4cf1 2026-12-05"
stage: "shots"
prove_by: "body_scale_smoke,relief_scale_smoke"
branch: "fix/pony-sampling-1205"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.948 — body_scale and relief_scale step checks sampled per rendered frame: a long frame leaves no sample past the door
## Goal and scope

wide15bake's gate failed tests/body_scale_smoke.gd "Into the Pony: at 1.000 short of the door (9.32 along, 1 frames) and
0.667 past it (0 frames), within 6.56: wrong []": one frame moved the body 6.5 m (a long frame building the rooms of
the step, Engine.time_scale 0.1 notwithstanding), so no sample stood past the door. The check read the body once per
rendered frame, so the machine's frame times decided it (AGENTS.md principle 2: a timing must never decide a rule).
relief_scale_smoke had the same per-frame trace_step() of its own.

Fix by rule: one trace for both, tests/step_trace.gd StepTrace.walk(): the step is requested, its own tweens (the
figure's or mount's move, the walker's door-size tween) paused and driven by Tween.custom_step() in fixed steps of
1/120 s of the walk's own time, the body sampled after each. No rendered frame between samples; the tolerance is
unchanged (the slack is the largest step's distance, at least 0.3, as before). The `slow` time-scale workaround
(FIX.601) and the two per-frame trace_step() copies are deleted.

Fact and owner: test infrastructure, no fact of the game.

## Acceptance

- body_scale_smoke and relief_scale_smoke trace every step through StepTrace.walk(); no per-frame step trace is left.
- "Into the Pony" holds on main, on fix/instance-cache-1205 and on land/wide15bake.

## Validation

body_scale_smoke and relief_scale_smoke on the three trees; quick gate.

## Decisions and evidence

The coordinator, 2026-12-05: "make the check frame-independent: drive the walk by position, or sample the body's scale
as a function of distance along the path from the walk's own record, never per rendered frame. Don't loosen its
tolerance." storage/perf/perf-rest-1205/NOTES.md.

## Handoff / resume

Updated: 2026-12-05 CET
Commit: branch fix/pony-sampling-1205
Implemented: StepTrace.walk(); both tests use it
Validation: see the hand-over line
Next action: none
Blockers / unverified: none
