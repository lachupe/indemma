---
id: "FIX.1146"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0fc5d52c029f 2026-12-15"
stage: "shots"
branch: "fix/ux-review-dec14"
stage_note: "landed 2026-12-15; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1146 — Keep in-game windows off the visible action and status rows

## Goal and scope

Keep windows inside the available HUD area (hud.dialog_area, Hud.window_area, ADR 0344).

## Acceptance

- Open Settings, Log and Inventory clear the action row, Stats and Room Info, even after widening Room Info.
- Expanding the fixed inputs in Client Settings keeps the controls reachable on a short screen.

## Validation

hud_track2_smoke, hud_corners_smoke, window_fit_smoke, settings_window_smoke and character_sheet_smoke.
Offline captures at 1280×800 and 1600×960 include all Settings sections.

## Decisions and evidence

The old floor ran through the action chips. Reserve the visible controls and the target row so
windows stay still as combat changes. Limit the default room width to the log column, preserve
manual resizing and scroll the editor between its tabs and footer.
