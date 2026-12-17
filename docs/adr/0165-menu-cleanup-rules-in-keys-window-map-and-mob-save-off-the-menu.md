# 0165 — Menu cleanup: the rules files live in the Keys and aliases footer; Load map XML and Save the mob database leave the menu as commands
Status: accepted
Date: 2026-11-28   Decided by: the user (via the coordinator)
Tags: ui, input, menus   Tickets: FEAT.386, FEAT.367

## The user's words
> We need to clean up the UI a bit more

(2026-11-28, going through the menus and asking what each of Rules, Load map XML, Demo studio, Save the mob database and
the Overlay submenu is for; the choices below are the user's answers, recorded in FEAT.386's Decisions.)

## Context
Settings › Data and logs held a Rules submenu (open the rules files' folder, Import, Export, Reload) that the Keys and
aliases window's footer already had, and Load map XML…, which only a developer uses (players play the shipped map). The
Developer submenu held Demo studio…, Save the mob database and the Overlay submenu.

## Decision
1. **Rules** (folder, Import, Export, Reload): in the footer of the Keys and aliases window (Settings › Keys and
   aliases, FEAT.367) only; the Settings › Data and logs copy is dropped.
2. **Load map XML…**: off the menu. It stays the `#loadmap [FILE]` command (no FILE: the file picker) and the `--map=`
   launch argument.
3. **Demo studio…**: stays under Developer.
4. **Save the mob database**: off the menu. The database saves itself (a minute after a change, and at the end of the
   session); the mob panel (F7) has a "Save database" button, and `#savemobs` does the same.
5. **Overlay submenu**: unchanged; it waits with FEAT.286 (retiring the editor), which the user holds.
6. Nothing is lost: every entry taken off the menu stays a command in the CommandRunner registry (`#rules`, `#import`,
   `#export`, `#reload`, `#loadmap`, `#savemobs`).

## Why
Why: not recorded beyond the request to clean up the UI; one place for each thing (the rules files beside the rules
they hold), and a developer's tools out of the player's way.

## Consequences
- `MainMenu.build_settings_entries()` registers no `game.rules.*` or `map.load` entry; `build_menu()` no
  `developer.save_mobs`. `CommandRunner` adds `loadmap` and `savemobs` (group Developer: a key bound to them answers only
  with the Developer menu on; typed, they always run). `MobPanel.save_now()`.
- tests/menu_smoke.gd: the old bars' Rules and Load map XML entries and Save the mob database now resolve to their
  commands (`still_there()`).

## Sources
FEAT.386 (Decisions), FEAT.367; src/runtime/app/main_menu.gd, src/runtime/app/command_runner.gd,
src/runtime/hud/keys_dialog.gd, src/runtime/hud/mob_panel.gd; tests/menu_smoke.gd.
