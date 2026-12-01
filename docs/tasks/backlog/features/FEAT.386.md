---
id: "FEAT.386"
kind: "feature"
status: "open"
priority: "P2"
area: "ui/menu"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: a6d5dde49 (2026-11-29) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.386 — Settings and Developer menu cleanup: Rules, Load map XML, Demo studio, Save the mob database, Overlay submenu
## Goal and scope

The user, 2026-11-28, going through the menus: "We need to clean up the UI a bit more", asking what each of these is for.
What they are today (origin/main 68d930301, `src/runtime/app/main_menu.gd`) and the proposal:

Settings > Data and logs
- **Rules** (Open the rules files' folder / Import / Export / Reload): the client's own `#alias`, `#bind`, `#var`, gag and
  highlight files in Godot's user folder (`CommandRunner`: #rules, #import, #export). Proposal: move to the Log and
  Transcript tab (which already has an "Open rules folder" button) or to Keys and aliases; drop the Data copy.
- **Load map XML...**: picks another MMapper map file to play on. Developer-only (players get the shipped map); proposal: move
  under Developer.

Developer menu
- **Demo studio**: a separate process for making demo shots (`explorer_root.gd`, TODO 7.14). Proposal: remove from the menu;
  start it from its own script/command line.
- **Save the mob database**: writes `data/mobs/mobs.json` from what the session learned (mob panel F7). Proposal: remove the
  menu entry; save automatically at session end (or keep only in the mob panel).
- **Overlay** submenu: the overlay is the user's own layer of hand map edits (`data/world_overlay.json`), on top of the shipped
  layers (`docs/map-model.md`): positions, sizes, sky, props, indoor/outdoor per room. Its items: Load overlay / Save overlay
  as / Default overlay (switch files), Indoor / outdoor (flip the current room between interior and outdoor look), Keep room
  props (copy the room's generated props into the overlay so they stop changing and can be edited), Props in this room.
  The user now sends edits rather than editing by hand (memory: user-sends-edits-not-hand-editing). Proposal: fold the whole
  submenu into "Edit the overlay" (the editor's own panel), drop Load/Save as/Default from the menu (save is automatic), keep
  Indoor/outdoor and Keep room props as editor tools.

## Acceptance

- Each item above either moved, removed or kept with the user's yes, recorded under Decisions.
- No command lost: everything removed from the menu stays reachable as a command (FEAT.365 registry when there).

## Validation

menu_smoke / hud_smoke updated; plain quick_gate.

## Decisions and evidence

The user's choices, 2026-11-28:
- **Rules** (folder, Import, Export, Reload): into the footer of the Keys and aliases window (FEAT.367), and the Data
  copy is dropped.
- **Load map XML...**: removed from the menu. It stays a command or launch argument.
- **Demo studio**: kept under Developer.
- **Save the mob database**: the menu entry is removed. It saves automatically at session end, and a button stays in
  the mob panel (F7).
- **Overlay submenu**: not decided. It waits with FEAT.286 (retiring the editor), which the user holds until the Codex
  review of the props editor is in. Leave it as it is.

## Handoff / resume

Updated: 2026-11-29 (worker on feat/settings-windows, with FEAT.367)
Commit: feat/settings-windows (see the hand-over line for the SHA)
Implemented: the user's choices, ADR 0165. Settings › Data and logs has no Rules submenu and no Load map XML…; the rules
files are the Keys and aliases footer (and `#rules`, `#import`, `#export`, `#reload`). Load map XML is `#loadmap [FILE]`
(no FILE: the picker) and `--map=FILE`. Developer › Save the mob database is gone: the database saves itself (a minute
after a change, and at exit, as before), the mob panel (F7) has "Save database", and `#savemobs`. Demo studio and the
Overlay submenu unchanged. tests/menu_smoke.gd: removed entries resolve to their commands (`still_there()`).
Validation: menu_smoke and the smokes listed in FEAT.367's Handoff; quick_gate and handover_check (see the hand-over).
Next action: land with FEAT.367.
Blockers / unverified: the Log and Transcript tab keeps its own "Reload rules" / "Open rules folder" (for gags and
highlights); the user's choice named only the Data copy.
