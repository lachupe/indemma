---
id: "FEAT.233"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.233 — Theme the base controls (buttons, fields, tabs, drop-downs, menus)
## Goal and scope

Windows use Godot's default grey buttons, fields, tabs, drop-downs, spin box and popup menus, which break the warm HUD look (`12-shop-for-sale.png`, `16-settings-1.png`, `18-game-menu.png`). `hud_theme.tres` styles only the `Hud*` variations and the tooltip. Theme the base control types in `HudPalette.write_theme()`: one place, every window changes.
Files: hud_palette.gd (`write_theme`), assets/ui/hud_theme.tres, tests/hud_palette_smoke.gd.
Overlaps FEAT.187 (menus grow: theme first), FEAT.58.

## Acceptance

- Button, LineEdit, TabBar/TabContainer, Tree, CheckBox, OptionButton, SpinBox, PopupMenu, separators and scroll bars draw in palette tokens at 11 px.
- A chosen tab and a pressed toggle are clearly told from the rest.

## Validation

Extend tests/hud_palette_smoke.gd for the theme entries; before/after shots of shop, Settings, sheet and the game menu.

Source: Fable UI/UX review 2026-11-12, T3. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions and evidence

- Decided by Fable, 2026-11-12, user asleep: font_size 11 per control type, not the theme's default size (that is
  FEAT.235's); chosen tab = window ground + 2 px accent top edge + title words, unselected = bare dim words; pressed
  toggle = pressed ground + accent edge + title words; lists and TabContainer without a ground of their own; check
  marks tinted good/off through checkbox_checked_color; Window and AcceptDialog themed here.

## Handoff / resume

Updated: 2026-11-12 (thinkpad-ui-style, branch fix/ui-window-style)
Commit: fix/ui-window-style (see the hand-over in FROM-LAPTOP.md)
Implemented: HudPalette.write_theme() themes Button, MenuButton, OptionButton, CheckBox, CheckButton, LineEdit, SpinBox,
TabBar, TabContainer, Tree, ItemList, PopupMenu, separators, scroll bars, Window and AcceptDialog in palette tokens at
SMALL_SIZE; a chosen tab has the window ground, a 2 px accent top edge and title words; a pressed toggle the pressed
ground, an accent edge and title words; hud_theme.tres re-baked.
Validation: hud_palette_smoke (every type themed, 11 px, chosen tab and pressed toggle apart, HudButton keeps its own
boxes); before/after shots of shop, Settings, skills, trophies, Log off and the game menu.
Next action: land with FIX.451 and FEAT.232
Blockers / unverified: CheckBox marks tinted through checkbox_checked_color (good) / unchecked (text_dim), not new icons
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by 63f00eb76 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
