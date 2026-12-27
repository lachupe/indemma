---
id: "FIX.2076"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "Transcript"
requests: ["044574c4e01c73f95d9e72c790b62563"]
verification: {"scenario": "A sent tell stands once in the Transcript"}
topic_plan: "self"
fast_check: "tell echo smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Sent tells once", "Transcript", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "fix/transcript-1227"
worktree: "mume3d"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Transcript", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/transcript-1227", "started": "2026-12-27T12:45:53Z"}
---

# FIX.2076 — A tell you send stands twice: the typed line and `You tell ...`
## Goal and scope

Request (the user, in game, 2026-12-27): "no need to duplicate tell kwadir and You tell kwadir ... this doubles. Not sure if Log output needs the second line, comms panel for sure does"
Outcome: a sent tell stands once in the Transcript; Communications keeps `You tell ...`.

## Acceptance

- `> tell Kwadir hello` followed by `You tell Kwadir 'hello'` shows one line in the Transcript. A group tell shows `> tell group hello` and MUME's `Ok.`: MUME sends no `You tell the group`, so its words stand once already.
- A tell the game refuses still shows what was typed.
- Communications shows `You tell Kwadir 'hello'` as before.

## Validation

A smoke on the echo and the reply, and on a refused tell.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/044574c4e01c73f95d9e72c790b62563.webp`. The picture shows the grey echo above the green line for each tell.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
