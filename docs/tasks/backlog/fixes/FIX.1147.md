---
id: "FIX.1147"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Codex"
stage: "gate"
branch: "fix/ux-review-dec14"
---

# FIX.1147 — Inset the pre-game controls and dismiss Start-up details when opening Settings

## Goal and scope

Give Sound, Settings and Quit equal clearance from the top and bottom of the startup frame.
Opening Settings dismisses the floating Start-up details (hud.startup_details_place,
LoadingPanel.details_corner). The progress line remains available.

## Acceptance

- Each corner control is centred inside the backing and clear of the border.
- Open Details then Settings. The line offers Details again and can reopen it.

## Validation

start_screen_smoke, login_dialog_smoke and an offline 1920×1080 capture with the Imladris palette.

## Decisions and evidence

The user's startup screenshot showed Settings touching the frame and Details covering Settings.
The shorter buttons had one pixel above and five below. Use the tallest visible control to size
the row, then pad its bounds. Observe the Settings window opening so all entry points dismiss Details.
