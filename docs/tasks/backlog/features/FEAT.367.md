---
id: "FEAT.367"
kind: "feature"
status: "done"
priority: "P2"
area: "hud/settings"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close all of this", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.367 — Client language 2: keys and settings windows laid out on the one bindings list

Area: hud/settings
Depends on: FEAT.365
Owner: unassigned

## Goal and scope

Spec: [docs/tasks/client-language/spec.md](../../client-language/spec.md). The user, 2026-11-27: "We need to clean up the settings and mouse and
keyboard settings dialogs". Lay out Settings › Keys and aliases on the one bindings list FEAT.365 leaves:
grouped by context (play, text, dialog, global), each row input ("F5", "Left on mob"), command, source (shipped,
preset, Core, Character); edit, unbind, Press… capture, reset to shipped. Aliases, variables and (after FEAT.368)
actions and gags tabs read the same files. The fixed native inputs at the foot, read-only. The separate "Mouse and
more" help goes into that foot, and says what the ghost is (Alt with W A S D Q E, or with the keypad: the eyes look
one room ahead and come back when Alt is let go; from FEAT.362, the user's live try of 2026-11-26). Then the same
pass over the other Settings tabs.

Absorbs what is left of FIX.458 (no tab holding only a button; Graphics notes in plain words) and FIX.469 (the
menu entry opens this window, no old dialog): check both against main first, the current docs say parts are built.

## Acceptance

- One list, one store: each row's command is what that input runs.
- No tab holds only a button; every way in opens this one window.

## Validation

Key layers and menu smokes; off-screen window shots as evidence (not acceptance).

## Decisions and evidence

Absorbing FIX.458/FIX.469 and checking them first: Fable, 2026-11-27.

## Handoff / resume

Updated: 2026-11-29 (worker on feat/settings-windows, with FEAT.386)
Commit: feat/settings-windows (see the hand-over line for the SHA)
Implemented:
- Settings › Keys and aliases (`KeysDialog`): tabs Bindings, Aliases, Variables, Actions, Gags, Buttons; each a table
  (the HUD's `TradeWindow.table()`) with a Source column (shipped / preset NAME / include:NAME / Core / Character).
  Bindings grouped by context (Play, While typing in a field, In a window, Everywhere); New, Save, Unbind, Press…, Reset
  to shipped (`CommandEngine.reset_binding()`); Actions and Gags: New, Save, Remove, Switch on/off; rows from shipped or
  include files can be overridden, not removed. An empty table says how to add one.
- The "Mouse and more" tab is gone: its help, rewritten plain and with the ghost (Alt with W A S D Q E or the keypad),
  and the fixed inputs (`InputBindings.NATIVE`) are a fold under the Bindings table (`KeysFoot`, src/runtime/hud/keys_foot.gd).
- Footer: Reset all keys to shipped (danger, left), "Rules files:" Open the folder, Import, Export, Reload (FEAT.386).
- Other tabs: the Settings window's page tabs fill the height (FIX.458's note: the list stopped half way); registry tabs'
  columns flow (HFlowContainer) instead of scrolling sideways; Interface's labels in third person are their own column,
  one line each ("Place names  [x] Show  [Normal]"); Log and Transcript's columns flow too (its Transcript column ran off
  at 1280x800); a check box's off mark is an outline (`HudPalette.unticked_mark()`: Godot's dark square was unseen, so
  an unticked row read as plain words).
- FIX.458 checked against main: the Keys tab is the editor (no tab of one button), Graphics notes are plain; left: the
  list's height, done here. FIX.469 checked: the menu entry opens this tab and the old dialog is gone; left: the help's
  place, done here (the foot).
Validation: menu_smoke, settings_window_smoke, keys_capture_smoke, slot_bindings_smoke, alias_buttons_smoke,
input_layer_smoke, client_bindings_smoke, mob_panel_smoke, log_settings_smoke, highlight_smoke, quiet_looks_smoke,
hud_palette_smoke, window_frame_smoke, window_region_smoke, architecture_smoke; quick_gate and handover_check (see the
hand-over). Off-screen captures (tools/hud_capture.gd --settings) in storage/settings-windows/.
Next action: land with FEAT.386; the user's look at the windows.
Blockers / unverified: no live look; the user may want the foot closed as shipped.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: a6d5dde49 (2026-11-29) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Branch notes 2026-12-16 (branch cleanup)

Notes from branch chore/record-718 copied 2026-12-16; branch deleted. The branch marked this ticket landed (aed458f61, 2026-12-01; keys_dialog.gd and keys_foot.gd came with the fresh-history import; FEAT.386 done; recorded 2026-12-02 by the Release build session). Main's `status` stays as it is until the board or acceptance moves it; src/runtime/hud/keys_dialog.gd and keys_foot.gd exist on main. Its "Try this" block, to be checked on a current build before it is shown to the user:

- Settings > Keys and aliases: one table per tab (Bindings, Aliases, Variables, Actions, Gags, Buttons), each row with where it comes from (shipped, preset, Core, Character).
- Bindings: grouped by Play, While typing, In a window, Everywhere; Press... captures a key; Unbind and Reset to shipped per row.
- The old "Mouse and more" tab is a fold under the Bindings table, and says what the ghost is (Alt with W A S D Q E or the keypad).
- The foot: Reset all keys to shipped, and the rules files' Open the folder, Import, Export, Reload.
- Settings tabs fill the window's height; an unticked box shows as an outline, not a dark square.

## Refresh 2026-12-22

On main since 2026-11-29: a6d5dde49 (old history, came over with the import aed458f614 of 2026-12-01). Its windows were laid out again by e323b49c8f (2026-12-12). "Land with FEAT.386" is over. Open: an independent review and the named check (tests/menu_smoke.gd).

## Closed by the user, 2026-12-25

> Close all of this

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
