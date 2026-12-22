---
id: "FIX.1153"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "412091a45d5c 2026-12-15"
closed: "2026-12-16"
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

## Closure on 2026-12-16

412091a45d reallocated width to copy options. All 1,477 startup and service checks passed, including compact height.

The user approved the UI branch on December 15 and the architecture review cleared it (board 481eba5c76f5). The branch landed through 07dc78d882. This legacy closure uses the recorded checks and branch approval under ADR 0370. No new screenshot verdict or individual acceptance is implied. File a recurrence if the symptom returns.
