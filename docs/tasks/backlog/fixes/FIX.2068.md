---
id: "FIX.2068"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Campfire and butchering shown"
requests: ["453e13d2b7d0ad25bc412ec3b2bdc314"]
verification: {"scenario": "A campfire made, seen on entry and burnt out is drawn and removed with the room lines"}
topic_plan: "self"
fast_check: "campfire smoke"
deep_check: "quick gate landing"
implementers: ["Campfire and butchering shown", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "feat/butcher-clock-1227"
worktree: "mume3d-butcher-clock"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Campfire and butchering shown", "machine": "archalpha", "worktree": "mume3d-butcher-clock", "branch": "feat/butcher-clock-1227", "started": "2026-12-27T12:26:12Z"}
---

# FIX.2068 — A campfire a player makes is not seen in the room
## Goal and scope

Request (the user, in game, 2026-12-27, room 515 Foothills): "campfile created by a player is not seen in the room"
Outcome: a campfire that burns in the room is drawn there, whoever made it, until it is gone.

## Acceptance

- A campfire made by the player or another player stands in the room as soon as the game shows it, burns, and goes when the game says so.

## Validation

A smoke on the room lines and packages of a campfire: made, seen on entry, burnt out.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/453e13d2b7d0ad25bc412ec3b2bdc314.webp`.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
