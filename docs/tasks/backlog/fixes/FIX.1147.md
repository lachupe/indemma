---
id: "FIX.1147"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0fc5d52c029f 2026-12-15"
closed: "2026-12-16"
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

## Closure on 2026-12-16

0fc5d52c02 sized the row from its tallest control and dismissed Details on Settings open. Startup controls were inspected at three display sizes.

The user approved the UI branch on December 15 and the architecture review cleared it (board 481eba5c76f5). The branch landed through 07dc78d882. This legacy closure uses the recorded checks and branch approval under ADR 0370. No new screenshot verdict or individual acceptance is implied. File a recurrence if the symptom returns.
