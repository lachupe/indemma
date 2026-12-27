---
id: "FIX.2078"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Transcript"
requests: ["888b47ca606bf08941eb44eba90f82b0"]
verification: {"scenario": "A pointer over the Transcript picks nothing in the world"}
topic_plan: "self"
fast_check: "hover smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Hover behind windows", "Transcript", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "fix/transcript-1227"
worktree: "mume3d"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Transcript", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/transcript-1227", "started": "2026-12-27T12:47:04Z"}
---

# FIX.2078 — The mouse over the Transcript shows tooltips of things behind it
## Goal and scope

Request (the user, in game, 2026-12-27): "in transcript mouse still shows tooltips for invisible objects behind"
Outcome: what a window covers is not hovered.

## Acceptance

- With the pointer over the Transcript, full screen or not, no name, card or highlight of the world behind it appears.

## Validation

A smoke: a pointer over the Transcript picks nothing in the world.

## Decisions and evidence

No picture was sent.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
