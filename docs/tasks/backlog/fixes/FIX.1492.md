---
id: "FIX.1492"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "On Mobile a figure at a door passes through steps of opacity"}
topic_plan: "self"
fast_check: "a smoke of BodyFade's steps"
deep_check: "tools/quick_gate.sh --landing"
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
