---
id: "FIX.2072"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
requests: ["c9edef4f58e217ce11c712b5841fb491"]
verification: {"scenario": "As the acceptance says, by smoke"}
topic_plan: "self"
fast_check: "ticket smoke"
deep_check: "landing gate"
---

# FIX.2072 — The Communications window cannot be moved
## Goal and scope

Request (the user, in game, 2026-12-27): "cannot move dialog of communications around."
Outcome: Communications moves and keeps its place as the other game windows do.

## Acceptance

- Dragging its head moves the window; the place is kept between starts; its reset puts it back.

## Validation

A smoke that drags the window and opens it again.

## Decisions and evidence

Picture: `<keep>/finds/request-pictures/c9edef4f58e217ce11c712b5841fb491.webp`. It is mounted as an overlay (src/runtime/hud/text_dialogs.gd ensure_comms_drawer), outside the moving of FEAT.684.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: fix
Blockers / unverified: none
