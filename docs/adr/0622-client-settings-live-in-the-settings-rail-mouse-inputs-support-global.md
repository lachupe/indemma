# 0622 — Client settings live in the Settings rail, mouse inputs support global and hold, and Settings and Keymap expand left to the Avatar edge and down to the action bar
Status: accepted
Date: 2027-01-01   Decided by: the user
Tags: hud, ui, windows, layout, settings, input, client   Tickets: FEAT.946

## Evidence
- 2027-01-01, design approval (`FEAT.946`): approved promoting all client configuration pages directly into Settings' left rail, unifying `#bind` console and UI capabilities, adding mouse wheel/extra-button support with live override warnings, and adding `#`/`$` completion with inline help in command editors.
- 2027-01-01, screenshot review: "Make the window big enough to contain the lower part always. Low, cover everything to the bottom (margin) and more to the left?" (chose expanding Settings downward to the bottom bar margin and left to the Avatar edge, revising ADR 0491 in part).
- 2027-01-01, Keymap review: "The keymap, resize, realign, reposition, but make sure the buttons are able to show for example 'score' fully".

## Context
Client settings (bindings, aliases, actions, gags/marks, variables, config files) previously lived behind a second tabbed dialog (`KeysDialog`) opened from a Settings sub-button, with inconsistent capture flows, missing `#bind` options (`global:`, `press:`, `release:`, `hold:`, `phys:`, bare modifiers, two-key combos), no override warnings against existing bindings or action slots, no command-language assistance, and narrow default bounds that clipped lower editor controls and 5-letter keycap labels on `KeymapOverlay`.

## Decision
1. **Promoted Settings rail.** Client configuration lives directly in `SettingsWindow`'s left rail under **Controls & Client** (`Mouse & Controls`, `Keymap & Bindings`, `Slots & Quick`, `Aliases`, `Actions & Events`, `Gags, Marks & Reactions`, `Variables`, `Files & Setup`), and `Log & Transcript` is embedded under **Look** rather than opening a separate nested dialog. The legacy `KeysDialog` modal is removed.
2. **Safe capture & full `#bind` parity.** Key capture cancels safely on `Esc` or outside click (with an explicit `Bind Esc` action), supports bare modifiers, two-key combos (ADR 0598), and `Physical` (`phys:`) matching, and exposes every `#bind` scope (`normal`, `line`, `text`, `global`), trigger (`press`, `release`, `hold`), and `Double` repeat in the UI.
3. **Mouse inputs & override warnings.** Mouse bindings support click, double-click (including `Mouse 4` / `Mouse 5`), scroll (`Wheel Up`, `Wheel Down`, `Wheel Left`, `Wheel Right`), `global:` scope on non-`Left`/`Right` mouse inputs, and `press:`/`release:`/`hold:` lifecycle on non-wheel mouse buttons. The editor warns live when a chosen input overrides another binding or an action/quick slot (`slot_owner`), and warns when duplicate commands exist across active bindings.
4. **Command editor assistance.** Multi-line command boxes offer live `#` client-command and `$` variable completion dropdowns with descriptions, quick-insert buttons (`+ $var`, `+ #client`), and an inline `?` quick-reference card linking to the full guide.
5. **Wide bounds for Settings and Keymap (revises ADR 0491 rule 1 in part).** `SettingsWindow` and `KeymapOverlay` use wide window bounds (`Hud.settings_region()` / `WindowPlace.place_wide()`): aligned left to the Avatar edge (`8 px` margin, still leaving the Avatar clear) and extending downward to the top margin above the bottom action bar, so lower editor forms remain in view and `KeymapOverlay` displays a single horizontal mouse bar with full 5-letter keycap labels (such as `score`). Other in-play HUD windows keep ADR 0491 rule 1's standard area right of Room Info and Log.

## Why
Eliminates nested dialogs and duplicated settings paths, gives UI users full parity with `#bind` and mouse controls without risking lost bindings or stuck `Esc` capture, helps players write `#`/`$` commands without memorizing syntax, and gives dense configuration and keymap views enough room to show forms and keycap labels cleanly while keeping the Avatar and bottom action bar clear.

## Consequences
- Revises ADR 0491 rule 1 in part for `SettingsWindow` and `KeymapOverlay`; ADR 0491 rules 5–9 (move, resize, persistence, type scale, UI scale) continue to govern both windows.
- `Log & Transcript` remains reachable from the Log quick gear (ADR 0571) and opens inside `SettingsWindow`, with line rules edited in `Gags, Marks & Reactions`.
- `src/runtime/hud/keys_dialog.gd` and `src/runtime/hud/keys_foot.gd` are removed; `docs/contracts/facts.json` records `bindings_page.gd`, `key_capture_control.gd`, and `rules_files_page.gd` under `input.binding` and `client.config_layers`.

## Sources
`FEAT.946`, `docs/adr/0491-windows-keep-the-player-s-room-and-controls-in-view-fit-their-content.md`, `docs/adr/0571-the-log-gear-opens-quick-options-and-the-full-settings-put-line-rules.md`, `docs/adr/0598-a-combo-fires-as-the-first-of-its-two-keys-is-let-go-a-key-of-a-combo.md`, `src/runtime/hud/settings_window.gd`, `src/runtime/hud/keymap_overlay.gd`, `src/runtime/hud/hud.gd`.
