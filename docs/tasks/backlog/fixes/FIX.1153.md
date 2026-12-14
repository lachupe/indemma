---
id: "FIX.1153"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Codex"
stage: "gate"
branch: "fix/ux-review-dec14"
---

# FIX.1153 — Keep tall profile forms inside the available window on compact displays

## Goal and scope

Fit the profile editor in hud.dialog_area (Hud.window_area) using the existing ui.window_fits layout contract. ProfileScreen.build_creation assigns space within the form.

## Acceptance

The preview, identity and copy controls remain visible inside the available height at compact sizes.

## Validation

start_service_window_fit_smoke, window_fit_smoke and tools/quick_gate.sh.

## Decisions and evidence

At 1280 by 800 the options column wrapped the copy choices and the editor exceeded its available height by 21 pixels. The wider options column takes the spare width from the shorter identity fields. All 1,477 start and service checks passed without adding a scroller.
