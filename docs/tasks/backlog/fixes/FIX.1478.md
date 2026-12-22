---
id: "FIX.1478"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "two captures of one list on one commit with @hide figure,particles,boats (FIX.1474 and FIX.1475 applied): every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "capture_console_smoke (#hide figure: check_hidden)"
deep_check: "pinA and pinA2: one list twice on one commit, every view max 0 or a scattered 1"
implementers: ["6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "Shaders track"]
landed: "9625fb7040e4 2026-12-22"
landed_work: "9625fb7040e4"
review: {"reviewer": "agent a5769dc9 (fresh, second look)", "model": "opus xhigh", "day": "2026-12-22", "sha": "9625fb7040", "verdict": "land", "check": ["test_verify_capture_runs.py"], "remaining": "capture_console_smoke once on the merged package tip; ticket-1 pinA/pinA2 measurement on the GPU", "source": "<storage>/topics/shaders-1221/1478-review-r2.md", "topic": {}, "recorded_by": "6046e22c-8cfd-419c-b4c0-1a2dccc455f2", "landed": "9625fb7040e4 2026-12-22"}
stage: "live"
stage_note: "Missing to close: the rest of the work: capture_console_smoke once on the merged package tip; ticket-1 pinA/pinA2 measurement on the GPU \u00b7 planned: measurement \u00b7 two captures of one list on one commit with @hide figure,particles,boats (FIX.1474 and FIX.1475 applied): every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0)"
---

# FIX.1478 — Captures with the player's figure or particles in view differ between runs: the figure fidgets on the wall clock and its loops start at a load-dependent frame; particles have no fixed seed
## Goal and scope

Request: the user, 2026-12-21 (workspace instructions, "Machine time"): "Be tripple careful with teh screenshots." Found by FIX.1474's second review (<storage>/topics/shaders-1221/1474-review-r2.md, R1), checked by the Shaders track lead by reading.

What happens: the player's figure stands at the centre of every close orbit view. It fidgets at wall-clock times with an unseeded random gap (src/runtime/bodies/entity_view.gd process_frame_work: `Time.get_ticks_msec()` and `randf_range(FIDGET_EVERY)`; the first gap set in src/runtime/bodies/body_model.gd where the body is made), its idle and swim loops start on the frame the body is made (load decides it), and `actions.drive_speed()` reads the wall clock. CPU particles have no fixed seed (src/runtime/world/place_particles.gd, src/runtime/bodies/fire_view.gd). Under a fixed step (FEAT.381) with the world hour held (FIX.1474) and the far land's clock on TIME (FIX.1475), these still differ between two runs of one list.

Why it matters: the PERF.179 list (23 close orbit views of 34) and the PERF.185, PERF.191 and PERF.192 lists are judged by the Shader session's threshold (2026-12-22: at most 1 step of 255, scattered, no shape in the mask). A figure-shaped box in every close view fails it, so the same-picture proofs cannot be made and their GPU runs are lost.

Outcome: a verification capture leaves out what cannot repeat. The capture console's `#hide` takes two more layers: `figure` (the player's figure with its mount, what it carries, its lights and so its shadow) and `particles` (every particle node in the tree and the weather view); `boats` (boats afloat rock on the wall clock, afloat_bob.gd; added by the census); `tools/verify_capture.sh` accepts `@hide LAYER,...` set-up lines; same-picture lists carry `@hide figure,particles,boats`. A census by reading names every other per-frame visual source on the wall clock or unseeded random that a capture can show (light flicker, sky, effects, weather), with file:line and whether the PERF.179/185/191/192 lists show it; each one shown there is left out or held in the same branch.

Constraints: tools only (tools/lib/capture_looks.gd, tools/verify_capture.sh and their docs); no change in play. Lists already shot stay as they are; the re-takes use new list files. Pictures for the user's look keep the figure.

Fact and owner: the layers a capture leaves out: tools/lib/capture_looks.gd (CaptureLooks).

## Acceptance

- Two captures of one list on one commit with `@hide figure,particles,boats` and FIX.1474 and FIX.1475 applied, close orbit views included: every view max 0 or a scattered 1 step (tools/capture_diff.py --threshold=0).
- `#hide figure` leaves the player's figure (with its mount and what it carries) and so its shadow out of each later shot and puts them back after it; `#hide none` brings every layer back. The carried lantern's light stays: it belongs to MapLighting, not to the figure.
- The census names each per-frame visual source on the wall clock or unseeded random that a capture can show, with file:line and whether the same-picture lists show it.

## Validation

Fast: tests/capture_console_smoke.gd drives `#hide figure` and checks the figure is left out of the shot and back after it. Deep: two captures of one list on one commit (pinA, pinA2) with `@hide figure,particles,boats`: every view max 0 or a scattered 1 step.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead after FIX.1474's review r2 (R1). Leave out, not hold: the same-picture lists test world shaders, not bodies; holding a pose would reach into EntityView's actions and blends. A body-shader proof would need a hold; not now (Fable's call, recorded here).

- 2026-12-22: the worker's census (<storage>/topics/shaders-1221/1478-notes.md) added boats afloat (afloat_bob.gd on the wall clock): a third layer `boats`.
- 2026-12-22: the carried lantern's light is kept in a shot with `#hide figure` (Shaders track lead, after review r2 R2-3): it is MapLighting's, set by the scene and not by a clock, and it lights the cave views the lists test; leaving it out would change the light the shaders are judged in. Reviews: r1 (Opus high) LAND and r2 (Opus xhigh, fresh) LAND @ 9625fb7040; <storage>/topics/shaders-1221/1478-review-r1.md, 1478-review-r2.md. r2's R2-1 (the settled gate misses the map's hooks and two fades) is FIX.1484.

## Handoff / resume

Updated: 2026-12-22
Commit: 9625fb7040
Implemented: layers figure, particles, boats in CaptureLooks; `@hide` set-up lines in verify_capture.sh; smoke check_hidden
Validation: none
Next action: one worker (Opus, medium), two reviews, then the pinA/pinA2 proof with FIX.1474 and FIX.1475.
Blockers / unverified: whether any of the 34 views shows particles or a flickering light (the census answers it).

## Independent review 2026-12-22 · 9625fb7040 · agent a5769dc9 (fresh, second look)

- reviewer: agent a5769dc9 (fresh, second look)
- model: opus xhigh
- day: 2026-12-22
- sha: 9625fb7040
- verdict: land
- check: test_verify_capture_runs.py
- remaining: capture_console_smoke once on the merged package tip; ticket-1 pinA/pinA2 measurement on the GPU
- source: <storage>/topics/shaders-1221/1478-review-r2.md
- recorded_by: 6046e22c-8cfd-419c-b4c0-1a2dccc455f2

## Note 2026-12-22

2026-12-22 23:45 coordinator: NOT on main. Merged into package h, then reverted out before it landed as efd2add370: capture_console_smoke '#discovery keeps the view and every character setting' red alone; first-parent bisect: first bad = merge of FIX.1474 (e95d44c037); 1478/1484/1493 build on it. The 'landed' line comes from old trailers and is wrong. Needs a new PLEASE LAND with new commits (Shader told).
