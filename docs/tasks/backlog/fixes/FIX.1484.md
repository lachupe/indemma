---
id: "FIX.1484"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "two captures of one list on one commit (pinA, pinA2 with FIX.1474, FIX.1475, FIX.1478): every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/capture_console_smoke.gd"
deep_check: "pinA/pinA2 capture pair on the test machine"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "FIX.1484 fixer", "Shaders track"]
landed: "7498fc826f87 2026-12-22"
landed_work: "7498fc826f87"
review: {"reviewer": "agent af22a97f (fresh, second look)", "model": "opus xhigh", "day": "2026-12-22", "sha": "7498fc826f", "verdict": "land", "check": ["capture_console_smoke"], "remaining": "capture_console_smoke not yet run (its new steps: settle checks at rooms_ready/camera_settled, the exit-line ease, #cam cut on/off); ticket-3 pinA/pinA2 capture pair on the GPU", "source": "<storage>/topics/shaders-1221/1484-review-r2.md", "topic": {}, "recorded_by": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "landed": "7498fc826f87 2026-12-22"}
stage: "live"
stage_note: "Missing to close: the rest of the work: capture_console_smoke not yet run (its new steps: settle checks at rooms_ready/camera_settled, the exit-line ease, #cam cut on/off); ticket-3 pinA/pinA2 capture pair on the GPU \u00b7 planned: measurement \u00b7 two captures of one list on one commit (pinA, pinA2 with FIX.1474, FIX.1475, FIX.1478): every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)"
---

# FIX.1484 — Captures shoot before the map's hooks finish building and inside the exit-line and land-cut fades
## Goal and scope

Request: FIX.1478 review r2 (2026-12-22, finding R2-1, <storage>/topics/shaders-1221/1478-review-r2.md), for the same-picture proofs. The user (2026-12-21): "Be tripple careful with teh screenshots." The Shader session's threshold (2026-12-22): "At most 1 step of 255 in any channel, scattered, no shape in the mask: the same picture... More than 1 step anywhere, or a mask that shows a shape, an edge or a flicker between frames: it does not land as 'same'".
Outcome: a capture's settled gate covers everything still building or fading, so the shot (taken at the next 240-frame boundary after settled, 0 to 239 frames later by load) sees one state. One predicate for "the map's window is still building" (not settled, surround, horizon, hooks), owned by MapWindow and read by both HeadlessWorld.busy() and CaptureEvents.parts(); today they are two lists and the capture's lacks `hooks_building()` (SideDraw tiles, CoverClutter chunks, MapFiller trees) and `horizon.building`. The camera part also waits for the exit lines' strength fade (about 18 frames, src/runtime/world/exit_lines.gd) and the land cut's hold and fade (about 14 frames, src/runtime/app/camera_controller.gd) at rest, through read-only predicates. Nothing changes how anything fades or draws. Out of scope: the 600 ms cap fade hold on the wall clock (instance_surround.gd, local_space_root.gd), stopping a run on a refused set-up line, FIX.1481's water levels, the 240-frame alignment.
Depends on: none (the proof copies take it with FIX.1474, FIX.1475, FIX.1478).
Constraints: FEAT.381 (shots aligned to 240 frames under a fixed step); each settled part is a predicate of the scene, never a time margin; ADR 0521.

Fact and owner: new if the worker finds the map's "still building" decided here; else none (a tool's gate).

## Acceptance

- A capture's settled is never true while the map's window builds anything that HeadlessWorld.busy() waits for: one predicate, read by both.
- A capture's settled is never true while the exit lines' strength or the land cut is still moving.
- Two captures of one list on one commit (pinA, pinA2, with FIX.1474, FIX.1475 and FIX.1478 applied): every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0).

## Validation

Fast: tests/capture_console_smoke.gd (at a settled shot the window builds nothing and both fades are at rest, read through the same predicates). Deep: the pinA/pinA2 pair on the test machine.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from FIX.1478's review r2. Run A (07:37, <storage>/topics/shaders-1221/179-shots/A/run/godot.log): shot gaps of 240 (13), 480 (16) and 720 (4) frames, so a view settles anywhere in the period and the shot follows 0 to 239 frames later. Lead's call: fix the gate (one API) rather than a frame margin after settled.
- 2026-12-22: both reviews found the exit lines' own rebuild (`_waiting`) unreported: ExitLines.building() added (it cannot hang offline; a stuck case ends on the console's 120 s watchdog with `hooks: true`). Side effect: HeadlessWorld.busy() also waits for that rebuild (perf_tour step latency may include it). Out of scope, noted: the 600 ms cap fade holds on the wall clock; the stairwell point of exit lines by load timing (exit_lines.gd:311-317).

## Handoff / resume

Updated: 2026-12-22
Commit: 7498fc826f (c24e5d5d31 + fix round)
Implemented: MapWindow.building() (not settled, surround, horizon, hooks) read by HeadlessWorld.busy(), CaptureEvents' rooms part and instance_cache_smoke; ExitLines.building() (its own rebuild, `_waiting`), ExitLines.at_rest() and CameraController.land_cut_at_rest() read by the capture's camera part; work() names them; smoke: settle checks at each rooms_ready/camera_settled, an exit-line ease, `#cam cut on|off`; facts row window.building; the readiness text as its own docs bullet.
Validation: reviews r1 (Opus high) FIX FIRST then LAND @ 7498fc826f, r2 (Opus xhigh, fresh) FIX FIRST then LAND @ 7498fc826f; quick.sh clean; merges clean onto origin/main, the proof copies and prep/afterbake-1222 @ 301cfbd98c. capture_console_smoke not yet run.
Next action: the package gate runs capture_console_smoke and instance_cache_smoke by name; then the pinA/pinA2 pair.
Blockers / unverified: the smoke's new steps have never run (no Godot during the memory shortage of 10:26).

## Note 2026-12-22

2026-12-22 23:45 coordinator: NOT on main. Merged into package h, then reverted out before it landed as efd2add370: capture_console_smoke '#discovery keeps the view and every character setting' red alone; first-parent bisect: first bad = merge of FIX.1474 (e95d44c037); 1478/1484/1493 build on it. The 'landed' line comes from old trailers and is wrong. Needs a new PLEASE LAND with new commits (Shader told).
