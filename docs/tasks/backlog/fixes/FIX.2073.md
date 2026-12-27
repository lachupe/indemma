---
id: "FIX.2073"
kind: "fix"
status: "open"
priority: "P1"
track: "Hardening"
area: "fix"
renamed_from: []
owner: "Group card"
requests: ["f779a31ee8d564a36985ffc51c6be352"]
verification: {"scenario": "A card with a health bar has no health word"}
topic_plan: "self"
fast_check: "group card smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Group card", "Group cards", "a8358f32-4336-57b9-99e6-a54794557bfe"]
stage: "in-progress"
branch: "fix/group-card-1227"
worktree: "mume3d"
assignment: {"session": "a8358f32-4336-57b9-99e6-a54794557bfe", "name": "Group card", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/group-card-1227", "started": "2026-12-27T12:46:23Z"}
---

# FIX.2073 — The word healthy goes from a group member's card
## Goal and scope

Request (the user, in game, 2026-12-27): "word "healthy" is not quite necessary when the hp bars ar ethere (groupie avatar info bar)"
Outcome: the card shows health by its bar alone.

## Acceptance

- With a health bar on the card no health word stands on it; the word stays in the tooltip.
- A state the bar cannot show (sleeping, resting, fighting) stays.

## Validation

The group card smoke.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/f779a31ee8d564a36985ffc51c6be352.webp`. Drawn by src/runtime/hud/group_frames.gd / unit_frame.gd.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
