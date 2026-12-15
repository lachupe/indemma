# 0235 — Windows take the area up to the player's frame; the inventory fills most of it
Status: superseded by [0344](../0344-core-hud-keeps-room-awareness-visible.md)
Date: 2026-12-03   Decided by: the user (via the coordinator)
Tags: ui, hud   Tickets: FEAT.475

## The user's words
> Let inventory dialog take more space. Allow all dialogs to take space up to avatars HP bars.

Later the same day, on the pictures:
> I think the inventory may take more horizontal space, much more really
> Dialogs may cover minimap

## Context
Windows stood right of the room info panel (ADR 0016), small beside it or large over it by a size button (ADR 0194);
the inventory had little room for the figure and the carried list at 1280x800 and 1280x1040. The verdict on the UI
package of 2026-12-03 also found windows under the loading line and the minimap.

## Decision
Every window and dialog stands in one window area, owned by the HUD (`Hud.window_area()`, used by `Hud.dialog_region()`,
`full_dialog_region()`, `settings_region()` and `WindowPlace.region()`):
- left: right of the player's frame (the avatar and its HP bars), of the group's column beside it and of any open
  left panel (`Hud.window_left()`); the room info panel no longer bounds a window;
- top: under the menu's row, and under the group's roster where it runs across the top (`Hud.window_top()`);
- bottom: above the action bar, the lower right's figures and system buttons, and the loading line
  (`Hud.window_floor()`);
- right: the screen's edge; a window may cover the minimap (the user: "Dialogs may cover minimap").
A window never covers the HP bars. The sheet (the inventory, the character sheet) fills the whole area
(`WindowPlace.fill()`). ADR 0194's two sizes and their size button are gone: one area.

## Why
The user wants the inventory, and every dialog, to have more room; the HP bars stay visible.

## Consequences
Supersedes ADR 0016 (the room info panel never covered) and ADR 0194 (two sizes). Checked by
`tests/startup_in_game_smoke.gd` (in play at 1280x800 and 1280x1040: every window inside the area and off the
frame, the inventory at least 60 % of it), `tests/window_fit_smoke.gd` and `tests/window_region_smoke.gd`.

## Sources
FEAT.475; the coordinator's message of 2026-12-03 with the user's words; `<storage>/ux-1203/VERDICT.md`.
