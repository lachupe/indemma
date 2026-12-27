---
id: "FIX.2075"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Status icons"
requests: ["2b5651b9ca065a59b5e5ede1add715b7"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "ticket smoke"
deep_check: "landing gate"
implementers: ["1d3cc1f5-008d-4257-be83-b46dd4ebb562", "Status icons"]
stage: "in-progress"
branch: "fix/status-icons-1227"
worktree: "mume3d"
assignment: {"session": "1d3cc1f5-008d-4257-be83-b46dd4ebb562", "name": "Status icons", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/status-icons-1227", "started": "2026-12-27T12:44:45Z"}
---

# FIX.2075 — The scroll icon beside the own status says nothing about what it is
## Goal and scope

Request (the user, in game, 2026-12-27): "what is this scroll in status bar of my chars avatar?"
Outcome: every icon in the status row says what it means on hover, and this one is recognisable or gone.

## Acceptance

- The scroll's meaning is named here; its hover says it in words.
- No icon of the row is without words.

## Validation

A smoke: every icon of the row has a tooltip.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/2b5651b9ca065a59b5e5ede1add715b7.webp`. It stood beside `standing` from about 13:13 on and stayed.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
