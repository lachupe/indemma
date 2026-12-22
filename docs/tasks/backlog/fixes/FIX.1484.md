---
id: "FIX.1484"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Shaders track"
verification: {"measurement": "two captures of one list on one commit (pinA, pinA2 with FIX.1474, FIX.1475, FIX.1478): every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/capture_console_smoke.gd"
deep_check: "pinA/pinA2 capture pair on the test machine"
stage: "in-progress"
branch: "fix/1484-capture-settle-1222"
worktree: "mume3d-capture-settle-1484"
stage_note: "capture settle gate: one building predicate, exit-line and land-cut fades"
assignment: {"session": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "name": "Shaders track", "machine": "archalpha", "worktree": "mume3d-capture-settle-1484", "branch": "fix/1484-capture-settle-1222", "started": "2026-12-22T08:57:35Z"}
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "FIX.1484 fixer", "Shaders track"]
review: {"reviewer": "agent af22a97f (fresh, second look)", "model": "opus xhigh", "day": "2026-12-22", "sha": "7498fc826f", "verdict": "land", "check": ["capture_console_smoke"], "remaining": "capture_console_smoke not yet run (its new steps: settle checks at rooms_ready/camera_settled, the exit-line ease, #cam cut on/off); ticket-3 pinA/pinA2 capture pair on the GPU", "source": "<storage>/topics/shaders-1221/1484-review-r2.md", "topic": {}, "recorded_by": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2"}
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

## Handoff / resume

Updated: 2026-12-22
Commit: none yet
Implemented: worker on fix/1484-capture-settle-1222 (brief <storage>/topics/shaders-1221/1484-brief.md)
Validation: none yet
Next action: worker READY, then reviews r1 (high) and r2 (fresh xhigh), then the smoke.
Blockers / unverified: none

## Independent review 2026-12-22 · 7498fc826f · agent af22a97f (fresh, second look)

- reviewer: agent af22a97f (fresh, second look)
- model: opus xhigh
- day: 2026-12-22
- sha: 7498fc826f
- verdict: land
- check: capture_console_smoke
- remaining: capture_console_smoke not yet run (its new steps: settle checks at rooms_ready/camera_settled, the exit-line ease, #cam cut on/off); ticket-3 pinA/pinA2 capture pair on the GPU
- source: <storage>/topics/shaders-1221/1484-review-r2.md
- recorded_by: 6046e22c-8cfd-419c-b4c0-1a2dccc455f2
