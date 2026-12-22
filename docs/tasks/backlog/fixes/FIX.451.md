---
id: "FIX.451"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FIX.451 — In-game windows stand in the dialog region, never over the room panel
## Goal and scope

Three in-game windows stand over the room panel: the shop (x 262-1020) and Skills (x 315-965) cut the room name line and every row at x 262, and the large map lies over the whole panel (`12-shop-for-sale.png`, `13-skills.png`, `19-large-map.png`). Cause: `Hud.add_popup()` centres on the full screen; the sheet and Settings use `dialog_region()` and are clear. Every in-game window (shop, skills, guild, inn, trophies, log off) should stand in `dialog_region()`.
Files: src/runtime/hud/hud.gd (`add_popup`, `dialog_region`, large-map placement), trade_windows.gd, skills_list.gd, app/session_controller.gd, app/log_off_controller.gd.
Overlaps FIX.351, FIX.363, FEAT.188 (same shop window): land first or together.
Decided (the user, 2026-11-12): the large map (M) may cover the room panel; it is the one recorded exception. Every other window stays clear.

## Acceptance

- With the room panel shown, no window's rectangle intersects it at 1280x800 and 1920x1080 (a rule test over every window the HUD takes in).
- The large map (M) is the one exception and may cover the room panel (the user, 2026-11-12); no other window does.

## Validation

A rule test that opens each window and compares its rect with the room panel's at both sizes; a live check per docs/manual/live-play.md (branch docs/live-play-manual): open shop, skills, inn, large map and look at the room name line.

Source: Fable UI/UX review 2026-11-12, T1. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions and evidence

- Decided by Fable, 2026-11-12, user asleep: one placing function (WindowPlace.window_rect() in WindowPlace.region()); the start
  screens take the same path (dialog_region() drops what does not show); the character windows' lift is a parameter, not
  a second path; a window larger than its region runs right and down, never over the room panel; a window too tall for
  beside the log stands over the log; Mount.POPUP/MODAL and the name add_popup stay; Godot's Window popups are a
  follow-up (FEAT.256), the developer pickers exempt.

## Handoff / resume

Updated: 2026-11-12 (thinkpad-ui-style, branch fix/ui-window-style)
Commit: fix/ui-window-style (see the hand-over in FROM-LAPTOP.md)
Implemented: Hud.add_popup() places every window it takes in with one function (WindowPlace.window_rect() in WindowPlace.region():
dialog_region(), else over the log, always right of the room panel; WindowPlace.place() on show, on size change and at each
layout()); the CenterContainer path is deleted; MapGate.lift() is gone: callers use WindowPlace.lift(); dialog_region() counts the room
panel, log and minimap only while they show. Godot Window popups split to FEAT.256.
Validation: tests/window_region_smoke.gd (every window found by its ground, at 1280x800 and 1920x1080, clear of the room
panel; window_rect() over a grid; the self-placing regions), tests/test_hud_window_rules.py (no centring box);
before/after shots arch storage-notes/ui-window-style-2026-11-12/.
Next action: land with FEAT.232 and FEAT.233 (one branch); morning live check with Idwar
Blockers / unverified: live check with Idwar is a morning check (the user asleep; off-screen shots instead)
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by 63f00eb76 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
