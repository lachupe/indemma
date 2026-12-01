---
id: "FEAT.256"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 7592b4ad4 (2026-11-14) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.256 — Godot Window popups stand in the dialog region (inventory bulk and destination dialogs, Keys help)
## Goal and scope

FIX.451 placed every Control window the HUD takes in (`Hud.add_popup()`) in `Hud.dialog_region()`. Godot's own Window
popups still centre on the whole screen with `popup_centered()` and can cover the room panel: the inventory's bulk and
destination dialogs (`inventory_window.gd`), the Keys and mouse help (`main_menu.gd`). Give them one path,
`WindowPlace.popup(window, size)` = `window.popup(Rect2i(WindowPlace.window_rect(region(size), size)))`, and forbid
`popup_centered` under `src/runtime/hud` and `src/runtime/app` (the developer file pickers and the overlay editor's
dialogs allowlisted: they are not in-game windows).
Files: src/runtime/hud/hud.gd, inventory_window.gd, app/main_menu.gd, tests/test_hud_window_rules.py.

## Acceptance

- No in-game Godot Window popup covers the room panel at 1280x800 and 1920x1080.
- `popup_centered` appears only in the allowlisted developer paths.

## Validation

Extend tests/window_region_smoke.gd with the Window popups; the forbid in tests/test_hud_window_rules.py.

## Decisions and evidence

Split from FIX.451 on the Fable adviser's advice (2026-11-12): FIX.451's acceptance names the windows the HUD takes
in; the Window and AcceptDialog look is already themed by FEAT.233 (window ground and edge, title colour).

## Handoff / resume

Updated: 2026-11-14, ui-tickets session (arch worktree ~/mume/indemma-ui-popups)
Commit: branch fix/ui-popups
Implemented: one path, WindowPlace.popup(window, wanted): the Window pops up at window_rect() in region() of the Hud it hangs under (a Window under no Hud stands in its viewport by the same rule), at the wanted size or its contents minimum, whichever is larger. The inventory bulk and destination dialogs and the data program question (DataProgramDialog) take it; the Keys and mouse help is gone already (FIX.469). tests/test_hud_window_rules.py forbids popup_centered in src/runtime/hud, app and features, allowing only the developer file pickers (*_picker.popup_centered_ratio) and the overlay editor props report; src/runtime/editor is not scanned (developer).
Validation: tests/window_region_smoke.gd: Window popups of 440x180, 460x380, 620x0 and 900x700 and the data program question, clear of the room panel at 1280x800 and 1920x1080; quick_gate, handover_check (see the PLEASE LAND line).
Next action: land; the next live check opens Get all matching and Move... from the inventory.
Blockers / unverified: no live look.
