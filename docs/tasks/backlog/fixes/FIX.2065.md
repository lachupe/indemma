---
id: "FIX.2065"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "Group card, moves, assist"
requests: ["34a75533102055ef769c2b9ebaa7c296"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "group card smokes"
deep_check: "landing gate"
implementers: ["Group card, moves, assist", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "fix/group-card-1227"
worktree: "mume3d-group-card"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Group card, moves, assist", "machine": "archalpha", "worktree": "mume3d-group-card", "branch": "fix/group-card-1227", "started": "2026-12-27T13:18:18Z"}
---

# FIX.2065 — The words leads and following are written over the name on a group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "group icon of kwadir is broke with leads - following written over it"
Outcome: the card shows the name whole and the relation words beside or under it, never over it.

## Acceptance

- Name, `leads`, `following` and the health word never overlap on a card, at every card size and for long names.

## Validation

A smoke that lays out a card with a long name and both words and checks the rectangles.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/34a75533102055ef769c2b9ebaa7c296.webp`. Drawn by src/runtime/hud/group_frames.gd (LEADS_TEXT). The card read `Kwadi` with `leads · following` over its end.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
