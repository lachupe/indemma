---
id: "FEAT.46"
kind: "feature"
status: "done"
priority: "P1"
area: "hud"
legacy_id: "FEAT.46"
owner: "unassigned"
closed: "2026-10-25"
---

# FEAT.46 — Alias panel in the stats corner: any alias placed as a button
## Goal and scope

The user, 2026-10-15, after reviewing their Powwow warrior setup for mume3d. "It should be possible to place any aliases on the aliases panel in the stats panel." The stats corner left room
for an alias row (FIX.214). Any alias (or Command) can be placed there as a button, with a short label; removing and
reordering by the mouse; saved in the profile (Core or Character). Shows also quick actions like `f` (wimpy 999 and
flee). Related: 8.13 smart action panel, 8.11 skills panel.

## Acceptance

- The player places, labels, reorders and removes alias buttons in the stats corner; they persist per profile.
- A button runs its Command exactly as typing the alias would.

## Validation

`tests/alias_buttons_smoke.gd` (explorer, no map, recording link): place/run/order/edit/remove/add, sections,
files, per character with the Core as fallback, the window's Buttons tab, the row over OB/DB/PB.

## Decisions and evidence

- Closed 2026-10-25 by test: alias_buttons_smoke (buttons placed, labelled, reordered, edited and removed; kept per profile in buttons.txt with the Core as fallback; a click runs the Command as typing the alias does), fast tier passed on 9bbb62649.

As built 2026-10-15, with FEAT.38's decision of the same day (small buttons in sections with a thin separator, set up
per character): `#button [-char] label=command`, `#button [-char] |name` (a section: a thin upright rule, its name
only listed), `#unbutton [-char] label`; files `buttons.txt`, `buttons-<name>.txt`, kept in the row's order. Per
character with the Core as fallback: a character with buttons of its own shows those alone, else the Core's. A
change made on the row while a character plays goes to its own set, started as a copy of the Core's; typed commands
follow the other rules (Core by default, `-char`). Labels at most 16 letters, no `=`, `;` or braces. Buttons are
status-line cells at the tiny size, parted by a faint `·`; a faint `+` adds; right click: Move left/right, Edit…,
Remove, Add a button…, Add a section…, asked in the Prompted field. A RAW Client command in a prompt
(`#prompt x: #button $0`) now takes the typed text as written (`CommandRunner.answer()`, `CommandEngine.run_client`).
A `draw <item>` button is just a Command (FEAT.38). No tooltips. Not built: drag-to-reorder (menu moves), a
section's visible title, alias references that follow a renamed alias.

## Handoff / resume

Updated: 2026-10-15 evening (local time)
Commit: 7a5819ab8 (+ test fix a83222be4) on branch `claude/input-combos-buttons-slots` (worktree /home/db/mume/mume3d-keys), from origin/main b5319495a
Implemented: `AliasButtons` (src/runtime/hud/alias_buttons.gd) in `Hud` over the stats with `aliases_rule`; `InputProfile` kind `buttons`; `CommandEngine` `#button/#unbutton`, `effective_buttons()`, `run_client()`; `CommandRunner` wiring, `answer()`, `ask_button()`; `PromptField.ask()` initial text; Keys and aliases Buttons tab; docs/menu-and-keys.md §12.
Validation: alias_buttons_smoke PASS (22 checks). Branch gate: quick_gate at a83222be4 PASSED 7/7 (alias_buttons, input_layer, key_combos, slot_bindings, scripts_compile, architecture, overlay_source; /tmp/mume3d-gate-124769); the wider run at 9faf63d07 passed 17 of 18 (key_layers, slot_keys, key_map, fight_keys, key_hints, menu, hud_round3, skill_slots, action_buttons, hud_lower_right, command_engine, input_layer and the new smokes; /tmp/mume3d-gate-80116), the one failure alias_buttons_smoke's leak check (an orphan node in the test), fixed in a83222be4.
Next action: the user sets up their swap sections (FEAT.38's remaining scope) and looks at the row on screen.
Blockers / unverified: the row's look on screen (never opened), crowding when many buttons are placed (the row grows left, no wrap), live MUME.
Proposed TODO / changelog text: FEAT.46: an alias row over OB/DB/PB: `#button label=command`, `#button |section`, right-click move/edit/remove/add; per character with the Core as fallback; buttons.txt in the profile folder; Keys and aliases has a Buttons tab. Unverified on screen.
