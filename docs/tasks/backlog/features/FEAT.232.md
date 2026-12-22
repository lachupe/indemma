---
id: "FEAT.232"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.232 — One window ground token (surface_window)
## Goal and scope

Windows and HUD read as two looks: thing cards are warm charcoal, while 16 windows hard-code the cool blue-black `Color(0.035, 0.05, 0.065, 0.98)` (`12-*`, `13-*`, `16-*`, `17-*`). Add one `surface_window` token (#0f0d0b at 0.98, `surface_dense` made opaque) so a palette change recolours every window.
Files: hud_palette_presets.gd, hud_palette.gd, the 16 window files, prompt_field.gd (all under src/runtime/hud/).

## Acceptance

- No `Color(0.035, 0.05, 0.065` remains in `src/`.
- Windows take `surface_window`; switching the palette recolours them.

## Validation

A grep/rule test for the literal; a palette-switch check in tests/hud_palette_smoke.gd; before/after shots of shop and Settings.

Source: Fable UI/UX review 2026-11-12, T2. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions and evidence

- Decided by Fable, 2026-11-12, user asleep: a helper (HudStyle.window_ground(window, margin)) rather than a theme
  variation, so each window keeps its margin until FEAT.234; the 0.96/0.97 alphas take the token's 0.98; classic's
  surface_window is classic's own surface_dense made opaque, Color(0.03, 0.05, 0.07, 0.98); the edge is the palette's
  `outline` (it was the charcoal EDGE constant in both palettes).

## Handoff / resume

Updated: 2026-11-12 (thinkpad-ui-style, branch fix/ui-window-style)
Commit: fix/ui-window-style (see the hand-over in FROM-LAPTOP.md)
Implemented: token surface_window (charcoal #0f0d0b at 0.98; classic its own surface_dense made opaque);
HudStyle.window_ground(window, margin) gives the 18 windows (the 16, room details and the profile screen) their ground and outline edge and
follows a palette change; prompt field and loot dialog take the token's 0.98; the shop list's cool ground is gone.
Validation: tests/test_hud_window_rules.py (no old literal, no window panel from a numeric colour), window_region_smoke
(each preset's surface_window reaches a window; text 7:1 and dim 4.5:1 on it), hud_palette_smoke.
Next action: land with FIX.451 and FEAT.233
Blockers / unverified: margins are still per window (FEAT.234 makes them one)
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by 63f00eb76 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
