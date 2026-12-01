---
id: "FEAT.365"
kind: "feature"
status: "open"
priority: "P2"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "triage 2026-11-30: Branch feat/client-bindings is merged into main: KeyMap/KeyMigration/OrderKeys deleted (0eb12c0ca), InputBindings the one resolver, client_bindings_sm"
---

# FEAT.365 — Client language 1a: every key and menu entry a binding to a command; #do and the key table removed

Area: gameplay/input
Depends on: FEAT.364 (order only; no code dependency)
Owner: unassigned

## Goal and scope

Spec: [docs/tasks/client-language/spec.md](../../client-language/spec.md), rules 1-7 and "Where things live". Restores 9.7's design (the user,
2026-10-15: "`#` client commands for everything"); 9.7's build laid bindings into `KeyMap` as layers, which gave
`#do` and ids like `door.open.west` (the user, 2026-11-27: "Why do we need this?").

- One resolver over the bind files: shipped `data/profiles/default/bindings.txt`, the chosen preset
  `data/profiles/presets/<name>.txt` ("indemma", "f3-target", "classic"; classic unbinds slots 5-12 with `#bind F5=`
  lines), Core, Character. `InputBindings.DEFAULTS`, `KeyMap.DEFAULTS`, `KeyMap.PRESETS`, `add_action()`,
  layers, `#do` and `MOVED` go; chord parsing moves to `InputBindings`; `KeyMap` is deleted.
- One registry of built-ins (`CommandRunner.add` with group and label) for the spec's groups Moving, Camera,
  Windows, Text, Rules, Slots (`#slot N` presses cell N). Menus, help (`help_lines()`) and key hints (`hint()`) are
  written from it plus the bindings.
- Every `keys.*` consumer moves to the resolver: about 20 files call `keys.matches/hint/chords`, including the
  windows' own keys (`inventory.gd`, `character_sheet.gd`, `skills_list.gd`, `trade_windows.gd`),
  `src/shared/rooms/edge_table.gd`, `src/shared/map/map_buildings.gd`, `KeyCombos` (`input_controller.gd:116`).
- Fight, order and call rows become shipped bindings to plain commands; the smart panel's and door row's rows are
  unbound until FEAT.370 and FEAT.369, their cells stay clickable.
- The action guard on the outgoing line (spec rule 7): a bound `flee`, `escape`, `kill`, `bash` asks
  `ActionModel.press()` as the key does today (`input_controller.gd:254-275`, `:312`).
- The keys window's list (`keys_dialog.gd:245-248`, `:371`) shows and writes plain bindings; its layout is FEAT.367.
- Migration of user files (spec): `#do X`, `#close`, `#keys` rewritten once with a `.bak`; `KeyMigration` deleted.
- Space: shipped `#bind Space=flee` on release; hold-and-click escape stays native and suppresses it.

## Acceptance

- A contract test forbids a `#do` handler, `add_action`, `KeyMap.DEFAULTS`/`PRESETS` and key-table ids (ratchet 0);
  `data/ui/action_rules.json`'s rule ids are not key-table ids and stay.
- For every shipped binding, a synthesized event runs exactly that command line.
- What the keys window lists equals what the resolver answers for each chord.
- `#bind` refuses a Camera/Windows command on an F key, a typing key while typing, and reports a chord taken from
  another binding; developer commands refuse while the developer switch is off.
- A keypad binding fires with the command line focused and with a menu open.
- A bound `flee` passes the action guard like a clicked cell; a typed `flee` is not guarded.
- A menu entry shows the key bound exactly to its command; a key bound to an alias shows on none.

## Validation

Command engine, input layer, key layers, menu, fight/slot/order key smokes rewritten to the new path; `tools/quick_gate.sh`. No golden of today's keys.

## Decisions and evidence

Fable's review, 2026-11-27: T1 split into FEAT.364/365/366; the keys window's list must change here because it
writes `#do` rows; the action guard moves to the outgoing line; one registry; shipped bind file paths; migration;
`#slot N` presses a cell (decided by Fable, 2026-11-27; the user may overturn); Space as a shipped binding.

## Handoff / resume

Updated: 2026-11-28 (UI fixes session; the user gave it this ticket instead of the laptop's session card)
Branch: feat/client-bindings (worktree indemma-bindings)
Plan: [feat-365-plan.md](../../client-language/feat-365-plan.md) (every old row and the command it became; decisions
"decided while building": `$follower` is the order bar's addressee, `#window line` focuses the command line, developer
windows are `#dev editor|mobs|collector`, `#assist`/`#rescue [worst]` are built-ins since they need the picked ally,
`#unslot N` empties a cell now that a bare `#slot N` presses it).
Implemented: InputBindings is the one resolver over the shipped default and preset files, Core and Character; KeyMap,
KeyMigration and OrderKeys deleted; FightKeys/GroupCalls keep no rows; the registry (`CommandRunner.add` with group
and label, `#help GROUP`); run_bound() with the action guard on bound lines; RulesMigration; the keys window lists
plain bindings; menus, cells, the fight line, the order bar and the calls show the key bound exactly to their command.
Validation: tests/test_no_key_table.py passes; client_bindings_smoke written, not yet run (a package held Godot).
Next action: compile, run client_bindings_smoke, move the old smokes that used the key table to the new path, gate.
Blockers / unverified: no Godot run yet.

## Triage 2026-11-30

Verdict a (fixed by another branch): Branch feat/client-bindings is merged into main: KeyMap/KeyMigration/OrderKeys deleted (0eb12c0ca), InputBindings the one resolver, client_bindings_smoke passes (92ac3a857), tests/test_no_key_table.py (d4cb91ead), ADR 0147 (17962af4d), smokes moved (3d79f0219); FEAT.362 record calls it landed (b8d09c974). The record's handoff text ('no Godot run yet') is stale. Not done: the user's eye on the keys window and menus. Table: docs/tasks/triage-stale-1130.md.
