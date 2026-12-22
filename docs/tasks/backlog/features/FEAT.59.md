---
id: "FEAT.59"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.59"
owner: "unassigned"
closed: "2026-12-17"
---

# FEAT.59 — No menu bar in play: a corner game menu, one tabbed Settings window, settings where they belong
## Goal and scope

The user, 2026-10-17 (UI topics round): "I want to hide menu in settings or special menus. For example: clicking on
avatar should open profile editor ... study current menu entries and group them by clusters or properties ... Can we
replace it with some simple settings scattered across the UI?" Design only for now; no worker until the user says so.

Study 2026-10-17 (from src/runtime/app/main_menu.gd and the registry, not docs/menu-and-keys.md section 1, which is out of
date): about 45 player entries in Game, Character, View, Map, Help, and about 25 Developer entries. Clusters:
session/account (MMapper link, Characters, Profile, Log off, Quit); character windows (Sheet, Skills, Inventory,
Trophies, Shop/Guild/Inn: all but Skills already on the system buttons or keeper card); settings (Graphics, HUD
palette, Keys and aliases, Rules, Lightning, Ground mist, Key hints); interface toggles (HUD panels, Quick actions,
Group frames, Room description, two Log/Transcript switches); camera/view (Large transcript, Large map, First person,
four presets, See-through walls, Exit lines, Orthographic, Full screen); map (Find a room, Go through, Discovery
switches, Load map XML); data/logs (Capture, Open session logs, Mobs where they belong, Rules import/export); Help;
Developer (Overlay, Sky, Room grid, Mobs, Collector, Studio). The avatar/unit frame has no click handler today.

## Decisions with the user (2026-10-17)

1. No menu bar in normal play. One small muted game-menu button in a corner opens the game menu: Settings, Help,
   Log off, Quit.
2. One Settings window with tabs: Graphics (today's Graphics dialog), Interface (HUD palette, HUD panels, Quick
   actions, Group frames, Room description, Key hints, and the camera/view toggles: Large map, First person, Large
   transcript, See-through walls, Exit lines, Orthographic, Full screen), Keys and aliases, Log and Transcript (today's
   FEAT.57 dialog), Comfort (Lightning flashes, Ground mist), Data and logs (Capture, Open session logs, Rules
   folder/import/export/reload, Load map XML, Mobs where they belong, Developer switch). Small entry points open the
   right tab: the prompt-line gear opens Log and Transcript.
3. The camera presets (Room view, Nearby view, Whole map, Face north) stay reachable as bindable actions and from a
   View section of the minimap's right-click menu; their toggles live in the Interface tab.
4. Room search: a small magnifier icon in the minimap's upper row; it uses the same input field as gtell, reply etc.
   (the prompt line's input), results and Go as today.
5. Clicking the avatar (top-left unit frame) opens the profile editor (the user's example).
6. Developer tools: a Developer submenu of the corner game menu, shown only while Developer is on (no bar).
7. Character windows keep their system buttons; Skills and spells gets one (today only in the menu).
8. MMapper link: toggled from the link status mark; Characters stays on the system button Account.

## Open questions

- Which corner the game-menu button takes (must not cover the room info panel or the minimap).
- Where Go through (the room's exits) lives besides the room right-click menu, if anywhere.
- Letter-key interface bindings (M, V, P, I) stay as shipped or move to bindable-only (standing rule: letter keys
  are for play).

## Acceptance

- In play no menu bar is shown; every former player entry is reachable through the game menu, the Settings tabs,
  the minimap (magnifier, right-click), the avatar, the system buttons or the prompt-line gear.
- tests/menu_smoke.gd is rewritten for the new places (no entry lost, Developer only while on).

## Validation

menu_smoke (rewritten), hud_smoke, input_routing_smoke, graphics_settings_smoke, log_settings_smoke, a new
settings_window_smoke.

## Handoff

Updated: 2026-10-17
Branch: claude/feat-59-menu (worktree ../indemma-feat59), cut from origin/main a7293a132; sha in the handover message.
Implemented (decisions 1-8):
- No menu bar. EdgeMenu (src/runtime/hud/edge_menu.gd) is two small drawn buttons in the top-right corner, on the game time's
  row over the minimap: the magnifier (Find a room…) and, in the very corner, the game menu (Settings…, Keys and
  mouse…, Log off…, Quit; the Developer submenu only while Developer is on). Corner chosen (open question 1): it
  covers neither the room info panel (top left, under the frame) nor the minimap, stays with the HUD panels off, and
  the large map leaves it free. Hud.layout() narrows the game time by the buttons' width; the bar's height is no
  longer reserved (left panels, dialog_region(), full_dialog_region() start at the margin).
- MenuRegistry stays the one tree; entries keep their ids and the top-level path names the place: Game, Settings/<tab>,
  Minimap/<section>, Character (system buttons), HUD (single controls), Developer. EdgeMenu still draws a drop-down
  for every top-level path, so tests can read and press any path.
- SettingsWindow (src/runtime/hud/settings_window.gd, new): tabs Graphics (GraphicsDialog embedded), Interface, Keys and
  aliases, Log and Transcript (LogSettingsDialog embedded), Comfort, Data and logs; rows drawn from the registry
  (checks, one drop-down per choice submenu, buttons), with keys; fills Hud.full_dialog_region(), never over the room
  info panel; Escape/× close. The prompt-line gear toggles it on Log and Transcript.
- Minimap right-click: on a room the room menu, then View (the four presets, still bindable) and Map (Find a room…,
  Go through as items, Discovery mode, hidden doors, Exit lines inside places); off a room the sections alone.
  Open question 2 (where Go through lives): the minimap's Map section, each exit an item.
- Room search: PromptField (the Prompted bindings' field) has a search mode, "find:", hosting the explorer's search
  line, results and Go; Go closes it, Escape cancels.
- Avatar: a left click on the portrait runs game.profile. Link mark (LinkStatus): a click runs game.link.
- System buttons: Skills (Scroll icon) runs character.skills. Log off… moved to the game menu (still under "…").
- Player-facing strings that named old menu paths updated (help text, discovery/profile notices, F6/F7 notices).
- Letter keys (open question 3): kept as shipped (M, V, P, I, Ctrl+T).
Validation: menu_smoke rewritten (tree, every entry of both old bars at its new place, each place reaching its
entries, Developer only while on), settings_window_smoke (new, fast), hud_smoke, input_routing_smoke,
graphics_settings_smoke, log_settings_smoke and the other tests that read old menu paths (key_map, discovery,
exit_lines, first_person, far_ways, quick_strip, weather, terrain, log_off, input_layer, demo_studio, unit_frame;
tools/hud_capture.gd follows the corner menu); quick_gate log in the shared notes (feat59-gate-2026-10-17.log): 19 of
21 green, red only terrain_smoke (R2c mask 1 wrong cell; course pair 8195/east) and exit_lines_smoke (Fornost ticked
lines, 8309-8415, Misty block 38 > 36), both red identically on origin/main f3cdbd032 run alone, unrelated to menus.
Unverified: nothing seen on screen (no captures asked for): the corner buttons' drawing, the Settings window's tab
layout, the prompt field's search mode with the results list. The bar's status line (room ids, last notice) is no
longer shown anywhere (EdgeMenu.status_text keeps it).
Next action: the user's look; then FEAT.59 done.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed on main: a3ed7c9ad (2026-10-21) names it; nothing reopened it (ticket cleanup 2026-12-01)

## Closed (2026-12-17)

Acceptance met in landed code: no menu bar, corner EdgeMenu (src/runtime/hud/edge_menu.gd), tabbed SettingsWindow (src/runtime/hud/settings_window.gd), tests/menu_smoke.gd and tests/settings_window_smoke.gd exist; stage note: landed on main a3ed7c9ad (2026-10-21), nothing reopened it. No broken verdict from the user.
