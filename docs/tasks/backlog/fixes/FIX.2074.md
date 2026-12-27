---
id: "FIX.2074"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "a8358f32-4336-57b9-99e6-a54794557bfe"
requests: ["5a2308d2f8289aeada0a67c9f28e2e80"]
verification: {"scenario": "After a prompt closes, the control that had the focus has it again"}
topic_plan: "self"
fast_check: "prompt field smoke"
deep_check: "landing gate"
stage: "in-progress"
branch: "fix/transcript-1227"
worktree: "mume3d-transcript"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "a8358f32-4336-57b9-99e6-a54794557bfe", "machine": "archalpha", "worktree": "mume3d-transcript", "branch": "fix/transcript-1227", "started": "2026-12-27T12:41:53Z"}
implementers: ["a8358f32-4336-57b9-99e6-a54794557bfe"]
review: {"reviewer": "Reviews (Antigravity)", "model": "Neon", "day": "2026-12-27", "sha": "c148b1890e", "verdict": "land", "check": ["transcript_key_smoke"], "source": "<storage>/reviews-1227/review-transcript.md", "topic": {}, "recorded_by": "a0e895b6-df63-46c6-abb0-413419ccc780"}
---

# FIX.2074 — After a report made in the full-screen Transcript the keys go to the world, not the command line
## Goal and scope

Request (the user, in game, 2026-12-27): "after reporting with full screen transcript, the ranscript looses focus, focus is in the main view window"
Outcome: closing the prompt gives the focus back to what had it.

## Acceptance

- With the Transcript full screen: report, answer or cancel the prompt and the picture question, and the command line has the caret again.
- The same for every prompt opened over the command line.

## Validation

A smoke on PromptField: focus before, after an answer, after Escape.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/5a2308d2f8289aeada0a67c9f28e2e80.webp`. src/runtime/hud/prompt_field.gd submit() and cancel() release the focus and give it to nobody.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none

## Independent review 2026-12-27 · c148b1890e · Reviews (Antigravity)

- reviewer: Reviews (Antigravity)
- model: Neon
- day: 2026-12-27
- sha: c148b1890e
- verdict: land
- check: transcript_key_smoke
- source: <storage>/reviews-1227/review-transcript.md
- recorded_by: a0e895b6-df63-46c6-abb0-413419ccc780
