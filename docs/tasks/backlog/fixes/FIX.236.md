---
id: "FIX.236"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
legacy_id: "FIX.236"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.236 — Details dialog too small: only 2-3 equipment rows fit
## Goal and scope

The user, 2026-10-17, testing FEAT.58 in main: "make dialog bigger, currently only like 2-3 lines of equipment fit into
the dialog. It can be considerably more."

Wanted: the details dialog (src/runtime/hud/examine_popup.gd) takes considerably more room beside the room info panel (up to
Hud.dialog_region() / full_dialog_region(), never over the room panel), so a fully dressed figure's equipment list
(about 20 slots) shows without scrolling on a normal window, with the description and actions still in view.

## Acceptance

- A figure with a full equipment list shows every row (or nearly all on small windows, then it scrolls).
- The dialog never covers the room info panel.

## Validation

examine_popup_smoke (size within the region, rows visible); the look is the user's.

## Decisions and evidence

- Closed 2026-10-25 by test: examine_popup_smoke (the details dialog stands inside the full dialog region, never over the room panel, and shows all 21 equipment rows), fast tier passed on 9bbb62649.

Recorded from the user's FEAT.58 check, 2026-10-17 (feature discussion session). Goes with FEAT.58 decision 8 (doll
button).

## Handoff (2026-10-17)

Branch `fix-ui-defects-2026-10-17` (worktree mume3d-ui-fixes); gate and SHA in the
coordinator handoff. What changed: the details dialog (src/runtime/hud/examine_popup.gd) is wider (460 + actions) and takes its height from
`Hud.full_dialog_region()` (from under the menu down to the lower panels, right of the room info panel), not the
character sheet's smaller region; the equipment list's room is computed from the left column alone (the action column
beside it no longer takes it), so the 21 rows of the test's fully dressed figure show without scrolling in the test window.
Validation: examine_popup_smoke (inside the full region, never over the room panel, 352 of 352 px of rows shown).
Not verified: the look on the user's screen.
