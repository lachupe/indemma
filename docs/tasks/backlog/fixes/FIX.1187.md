---
id: "FIX.1187"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At 1280x800 and 1920x1080 a drag past 0.45 widens Room Info up to the free space beside the minimap and no further; a saved width wider than the free space shows at the free space and reads back"}
topic_plan: "self"
fast_check: "hud_corners_smoke"
deep_check: "room_card_smoke, hud_resize_smoke"
landed: "27431337fdf7 2026-12-20"
implementers: ["59a4b931-998e-4aad-9d0d-2ffae72e1762"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "27431337fd", "verdict": "land", "check": ["hud_corners_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "27431337fdf7 2026-12-20", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1187 — Room Info drags as wide as the free space beside it; no fixed screen share
## Goal and scope

Request: the user, 2026-12-16, on Room Info's width: "width limit at 1146 (i mean width default setting, allow the user
to drag it as he wants)"; answering board question 1f8d28ee1a4c (12-16 14:48): "Drag up to the free space beside the
panels on its right (no fixed share)".
Outcome: dragging Room Info wider stops only at the free space beside the panels on its right, not at 0.45 of the
screen; a saved width is kept up to that space. The default stays the FIX.1146 width (ADR 0394).
Depends on: none
Constraints: ADR 0394 (default width), ADR 0344 (core HUD keeps room awareness visible), FIX.1146 (windows clear the
action and status rows).

Fact and owner: Room Info width: `Hud.room_card_width()`, `Hud.window_width()`, `Hud.resize_room()` and the saved-layout
read in `src/runtime/hud/hud.gd`.

## Acceptance

- At 1280x800 and 1920x1080, a drag wider than 0.45 of the screen widens Room Info up to the free space beside the
  panels on its right, and no further.
- The width is kept after a restart; a saved width wider than today's free space shows at the free space.
- The default width (no drag) is unchanged.

## Validation

room_card_smoke and hud_corners_smoke: a drag past 0.45 of the screen widens the card up to the free space; the saved
width reads back.

## Decisions and evidence

The user's answer above; ADR 0394 records the default. Raised by mume-e3 while fixing room_card_smoke (2026-12-16).

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: none
Validation: none
Next action: replace the 0.45 cap for Room Info's drag and saved width with the free space beside the panels on its right.
Blockers / unverified: none

## Independent review 2026-12-22 · 27431337fd · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 27431337fd
- verdict: land
- check: hud_corners_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
