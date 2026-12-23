---
id: "FIX.1507"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "capture_console_smoke: after a #graphics change to an uncompiled feature, shaders_ready stays false until FeatureWarm is done and no choice is held"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "tests/capture_console_smoke.gd"
deep_check: "none"
landed: "67258947f9f6 2026-12-23"
landed_work: "18281949d3a7"
proven: "5ac364e77a0f 2026-12-23 capture_console_smoke"
proof_landing: "67258947f9f6 2026-12-23"
implementers: ["Shader", "a0f3e61f-8aa3-52d3-afe6-f36ffda03312", "mume-14"]
review: {"reviewer": "reviewer", "model": "claude-sonnet-5-5", "day": "2026-12-23", "sha": "18281949d3a7", "verdict": "land", "check": ["capture_console_smoke"], "source": "/home/aza/mume/storage/topics/shaders-1221/landed-1223-review.md", "landed": "67258947f9f6 2026-12-23", "topic": {}, "recorded_by": "a0f3e61f-8aa3-52d3-afe6-f36ffda03312"}
closed: "2026-12-23"
---

# FIX.1507 — A capture's shaders_ready waits for neither FeatureWarm nor a held Graphics choice, so a #shot after a #graphics change can show the old look
## Goal and scope

Request: found by PERF.190's review r2 (agent ad16e598, Opus xhigh, 2026-12-22, round 2, <storage>/topics/shaders-1221/190-review-r2.md): "a `#shot` can catch the old look, because `shaders_ready` in `capture_events.gd` waits for neither FeatureWarm nor holds. This gap is old, and this branch widens it. The fix is to also require that FeatureWarm is not running and no choice is held." The user (2026-12-21): "Be tripple careful with teh screenshots." The lead confirmed the line on origin/main 4d94045b67 and on prep/afterbake-1222 6bdcb25ae7: `var shaders: bool = app.startup_watch.warmup.stage == ShaderWarmup.Stage.OFF and land_warmed()` (tools/lib/capture_events.gd).
Outcome: a capture's shaders_ready (and so settled) holds while FeatureWarm compiles or while any Graphics choice is held at its old word (ADR 0478 item 5), so a picture taken after a `#graphics` change shows the chosen look, never the held one. Out of scope: FeatureWarm itself, the hold rule, PERF.190's land row.
Depends on: none (PERF.190 widens the gap: once it lands, terrain lighting is a held row too).
Constraints: ADR 0478 item 5 (one Apply path: held at the old word until FeatureWarm compiled the new kinds). The capture reads the game's own state through public calls (MapLighting's feature_warm.running(), GraphicsSettings.is_held over FeatureGroups.CHOICES), no second rule of its own. FIX.1484's settle predicates are the model for a capture event that waits on a system.

Fact and owner: render.warm_features (owner src/runtime/render/feature_groups.gd:FeatureGroups); the capture is a reader.

## Acceptance

- After `#graphics` changes a Graphics choice whose feature is not yet compiled, `#wait settled` (and a `#shot`) waits until FeatureWarm has finished and no choice is held; the shot reply says so.
- With nothing held and FeatureWarm idle, nothing changes against today.

## Validation

Fast: capture_console_smoke, a step that changes a choice to an uncompiled feature and checks shaders_ready stays false until the hold drops (it must fail on today's main). Deep: none.

## Decisions and evidence

- 2026-12-22: filed by the Shaders track lead from PERF.190's review r2; line read on origin/main and prep/afterbake-1222.

## Handoff / resume

Updated: 2026-12-22
Commit: none
Implemented: nothing yet
Validation: none
Next action: add the two conditions to shaders_ready (and its doc line in the file's header list), with the smoke step.
Blockers / unverified: none

## Independent review 2026-12-23 · 67258947f9f6 · fresh reviewer agent of the Shaders track (round 2)

- reviewer: fresh reviewer agent of the Shaders track (round 2)
- day: 2026-12-23
- sha: 67258947f9f6
- verdict: land
- check: capture_console_smoke
- remaining: capture_console_smoke not run in Godot yet
- source: storage/topics/shaders-1221/batch-1223-review.md
- recorded_by: a0f3e61f-8aa3-52d3-afe6-f36ffda03312

## Independent review 2026-12-23 · 18281949d3a7 · reviewer

- reviewer: reviewer
- model: claude-sonnet-5-5
- day: 2026-12-23
- sha: 18281949d3a7
- verdict: land
- check: capture_console_smoke
- source: /home/aza/mume/storage/topics/shaders-1221/landed-1223-review.md
- recorded_by: a0f3e61f-8aa3-52d3-afe6-f36ffda03312
