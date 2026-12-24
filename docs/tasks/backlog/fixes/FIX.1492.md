---
id: "FIX.1492"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"scenario": "On Mobile a figure at a door passes through steps of opacity"}
topic_plan: "self"
fast_check: "a smoke of BodyFade's steps"
deep_check: "tools/quick_gate.sh --landing"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-24", "sha": "81f6d9d9827b", "verdict": "land", "check": ["body_fade_steps_smoke"], "source": "<storage>/topics/bugfixing-1223/review-client.md; the user accepted the Mobile picture 2026-12-24", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session", "mume-9f"]
stage: "handed-over"
branch: "fix/1492-door-fade-b-1224@81f6d9d9827bfa0f32715a251c73c436f206ac38"
worktree: "mume3d-bf-client"
stage_note: "gate PASSED 733 s, figure_states and warm_kinds green, review LAND, the user's yes 2026-12-24; no bake"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-client", "branch": "fix/1492-door-fade-b-1224@81f6d9d9827bfa0f32715a251c73c436f206ac38", "started": "2026-12-24T01:09:18Z"}
---

# FIX.1492 — On Mobile and Compatibility, figures do not fade in and out at doors: only Forward+ draws a mesh's transparency
## Goal and scope

Request: none from the user; the review of FEAT.524's fading, 2026-12-22 (below).
Outcome: A figure walking in or out at a door fades on Forward+, Mobile and Compatibility.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: none (src/runtime/bodies/body_fade.gd)

## Acceptance

- On Mobile and Compatibility a figure at a door passes through several steps of opacity.
- Forward+ looks as before.
- The number of extra materials is bounded.

## Validation

- A smoke of BodyFade's steps on each renderer's path.
- A picture on Mobile of a figure half faded.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Evidence, 2026-12-22

Found by the review of FEAT.524's fading. Godot 4.7.2's class reference on GeometryInstance3D.transparency: only supported on Forward+, ignored on Mobile and Compatibility; the renderer source agrees. BodyFade.apply() fades figures at doors with it, so on Mobile (the automatic choice on integrated graphics, ADR 0031) a figure pops in and out at a door. BodyFade.veil() (branch feat/skill-fade-524-1222) shows the way with MaterialLibrary.see_through(); a fade needs steps, so mind the number of twins (one per material and opacity). Done: a figure walking in or out fades on all three renderers, seen in a picture on Mobile.

## Independent review 2026-12-23 · 592586b9523e · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 592586b9523e
- verdict: land
- check: body_fade_steps_smoke
- source: <storage>/topics/bugfixing-1223/review-client.md; review started by the Bugfixing session, which led the builder
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-23

Mobile picture taken 2026-12-23: <storage>/topics/bugfixing-1223/door-fade-half.png. The figure fades; at half fade the legs show through the skirt, because the variant that hides it (front_depth) is not warmed on skinned meshes. The user's look is asked, not answered yet.

## Note 2026-12-24

The user, 2026-12-24, on the question whether the fade may land although the legs show through the skirt at half fade on Mobile and Compatibility: 'Yes (recommended): it only shows for a moment, and only in those modes. Ok'. Picture shown: storage topics/bugfixing-1223/door-fade-half.png.

## Independent review 2026-12-23 · 0e2d50407865 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 0e2d50407865
- verdict: land
- check: body_fade_steps_smoke
- source: <storage>/topics/bugfixing-1223/review-client.md; judged as 961436b4b2, the same lines moved onto main by cherry-pick; the Mobile picture was accepted by the user 2026-12-24
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Independent review 2026-12-24 · 81f6d9d9827b · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-24
- sha: 81f6d9d9827b
- verdict: land
- check: body_fade_steps_smoke
- source: <storage>/topics/bugfixing-1223/review-client.md; the user accepted the Mobile picture 2026-12-24
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
