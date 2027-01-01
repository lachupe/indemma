---
id: "FEAT.942"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Targeting & spellcasting redesign"
verification: {"test": "targeting_selection_spellcasting_smoke, slot_panel_redesign_smoke, action_bar_smoke, client_settings_smoke, slot_bindings_smoke, slot_switch_smoke, test_hud_style_contract, test_fact_owners"}
topic_plan: "self"
fast_check: "targeting_selection_spellcasting_smoke, slot_panel_redesign_smoke, action_bar_smoke"
deep_check: "quick_gate --landing"
review: {"reviewer": "indemma-reviewer-large (pro, pass 2 + delta)", "day": "2027-01-01", "sha": "b1576e44a97d", "verdict": "land", "check": ["targeting_selection_spellcasting_smoke", "thing_card_smoke", "loot_dialog_smoke", "unit_frame_smoke", "inventory_smoke", "badges_smoke", "bottom_bars_smoke", "client_bindings_smoke", "follower_frames_smoke", "first_press_smoke", "key_hints_smoke", "status_line_smoke", "action_bar_smoke", "client_settings_smoke", "slot_panel_redesign_smoke", "architecture_smoke", "test_fact_owners.py", "test_hud_style_contract.py"], "source": "<storage>/reviews/feat942-final-b1576e44a9.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Targeting & spellcasting redesign"]
stage: "handed-over"
branch: "feat/targeting-selection-spellcasting@b33373f9a6"
worktree: "mume3d-targeting-redesign"
stage_note: "Implemented unified Blue Selection (hud.selection), Red Target for objects/doors, MUME-help skills.json aim modes, client-local HUD spellcasting effort ($effort), per-spell casting speed, and highlighting across 3D/Room Card/Group Frames/UnitFrame/Inventory. Independent Pass 2 + delta review LAND (<storage>/reviews/feat942-final-b1576e44a9.md). Landing gate 17/18 Godot + 28/29 Python green; only reds are pre-existing on origin/main (old_kit_smoke room 101801 / MAPEDIT.1857 and test_project_audit ADR 0620)."
assignment: {"session": "Targeting & spellcasting redesign", "name": "Targeting & spellcasting redesign", "machine": "archalpha", "worktree": "mume3d-targeting-redesign", "branch": "feat/targeting-selection-spellcasting@b33373f9a6", "started": "2027-01-01T22:10:31Z"}
---

# FEAT.942 — Targeting, unified selection, highlighting, and per-spell casting speed
## Goal and scope

Request: The user, 2027-01-01: "I think we also need to rework the 'targeting' system a bit. Selection and highlighting. Spells may be cast on self, target (including self, when nothing added 'cast cure serious') and room or object. We need to allow selection and targeting everywhere. Mostly selection, really, just targeting is separated for safety concerns... Also spells need spellcasting affecting them, THOUGH, you do not want all spells to be affected, very likely. Either players cover this themself through aliases and then we do not mess with it (only provide the variable from spellcasting selector) OR in our case allow clicking that spell speed affect this spell. Then, inventory dialogs, objects in room etc should all be selectable and spell clicked in slot or quick panel should then apply to this selection. Attack spells use target, right clicking and red selector. Sometimes also required to pick AN OBJECT (web, door with fire spells, curse spell on objects etc)" and "Go on, do the studies".
Outcome: Unified Blue Selection (`SelectionState`) across figures, self, room objects/corpses/webs, inventory/worn items, and doors; Red Target (`TargetState`) extended to support objects and doors in addition to figures; right-click on room objects sets Red Target while left-click selects (Blue) and opens examine/ThingCard; MUME-help-verified `data/ui/skills.json` execution metadata (`aim`, `effort_default`); client-local HUD Spellcasting selector driving `$effort` and per-spell casting speed (`Follow HUD` / `Server default` / `Fixed`), defaulting ON only for combat spells (including `block door` and `break door`); persistent blue/red highlighting across 3D (`ThingOutlines`), Room Card (`RoomList`), Group Frames, Inventory, and HUD `VariablesLine` (`sel:` pill). Pure runtime/HUD GDScript + JSON + tests; zero map bake.
Depends on: FEAT.940 (branch `feat/slot-panel-redesign`)
Constraints: ADR 0574 (left selects blue, right targets red; extended to room objects per user 2027-01-01), ADR 0556 (revised in part: HUD spellcasting selector & `J` drive client-local `$effort` and opted-in slots without sending server-wide `change spellcasting`), ADR 0483, ADR 0491.

Fact and owner: `new: hud.selection` owned by `src/runtime/world/target_state.gd:select_thing` (and `hud.action_slots` owned by `src/runtime/hud/action_bar.gd:swap_slots`).

## Acceptance

- ticket-1: Unified Blue Selection (`$selected`) works across figures (3D, Room Card, Group Frames), self (player frame), room objects/corpses/webs (3D, Room Card), inventory and worn items (`InventoryWindow`), and doors; `VariablesLine` displays a blue `sel:` pill when non-empty.
- ticket-2: Right-clicking a room object sets Red Target (`$target`, red highlight); left-clicking selects (Blue) and opens examine/ThingCard; Red Target supports figures, room objects, inventory/worn items, and doors (via right-click on room items, `Shift+Right-click` or context menu on inventory/doors, or `#target`).
- ticket-3: `data/ui/skills.json` encodes MUME-help-verified execution modes (`self`, `area`, `foe`, `foe_or_obstacle`, `foe_or_object`, `ally_or_self`, `ally_only`, `ally_or_object`, `object`, `object_or_figure`, `door`, `door_or_object`, `effort_or_dir`, `prompted`), and `ActionButtons` resolves targets safely (beneficial spells read Blue Selection when ally/self and default to bare self; combat spells read Red Target only; object/door spells read Blue Selection or `$door`; `curse`/`dispel magic` read Red Target or Blue-selected object, never a blue-selected figure).
- ticket-4: HUD Spellcasting selector (`StatsBar.effort` and `#change cast` / `J`) is client-local, exposing `$effort` without sending server-wide `change spellcasting` to MUME; `ActionButtons`, `SlotPopover`, and `SlotsPage` provide per-slot casting speed (`Follow HUD` / `Server default` / `Fixed`), defaulting to `Follow HUD` only for combat spells (including `block door` and `break door`) and never rewriting custom commands or player aliases.
- ticket-5: 3D `ThingOutlines`, `RoomList` (`things_list` + `people_list`), `GroupFrames`, and `InventoryWindow` reflect Blue Selection and Red Target consistently.

## Validation

Fast checks: `targeting_selection_spellcasting_smoke`, `slot_panel_redesign_smoke`, `action_bar_smoke`, `client_settings_smoke`, `slot_bindings_smoke`, `slot_switch_smoke`, `test_hud_style_contract`, `test_fact_owners`.
Deep check: `quick_gate --landing`.
Unverified until live play: 3D rim visual appearance and live MUME spell casting responses.

## Decisions and evidence

- The user, 2027-01-01 (Q1): Plain Right-click sets Red Target on room objects too; Left-click opens examine/ThingCard and also selects (Blue).
- The user, 2027-01-01 (Q2): HUD Spellcasting selector (`StatsBar.effort`, `J`, `#change cast`) is client-local — drives `$effort` and opted-in `Follow HUD` slots inline (`cast <effort> 'spell'`), leaving MUME's server default untouched unless the user explicitly runs `change spellcasting`. (Revises ADR 0556's `J` behavior.)
- The user, 2027-01-01 (Q3): Default `Follow HUD` casting speed ON only for combat spells (including `block door` and `break door`); heals, buffs, and utility spells default to Server default (`"none"`).

## Handoff / resume

Updated: 2027-01-01T17:20:00+01:00
Commit: pending
Implemented: ticket created; implementation starting on `feat/targeting-selection-spellcasting`
Validation: pending
Next action: implement SelectionState/TargetState extensions, skills.json metadata, client-local effort, highlighting, and per-slot speed UI
Blockers / unverified: live visual look and live MUME responses

## Independent review 2027-01-01 · 0dcd9ae8adf7 · indemma-reviewer-large (pro, pass 2)

- reviewer: indemma-reviewer-large (pro, pass 2)
- day: 2027-01-01
- sha: 0dcd9ae8adf7
- verdict: land
- check: targeting_selection_spellcasting_smoke, thing_card_smoke, loot_dialog_smoke, unit_frame_smoke, inventory_smoke, badges_smoke, bottom_bars_smoke, client_bindings_smoke, follower_frames_smoke, first_press_smoke, key_hints_smoke, status_line_smoke, action_bar_smoke, client_settings_smoke, slot_panel_redesign_smoke, architecture_smoke, test_fact_owners.py, test_hud_style_contract.py
- source: <storage>/reviews/feat942-final-0dcd9ae8ad.md
- recorded_by: unregistered

## Independent review 2027-01-01 · b1576e44a97d · indemma-reviewer-large (pro, pass 2 + delta)

- reviewer: indemma-reviewer-large (pro, pass 2 + delta)
- day: 2027-01-01
- sha: b1576e44a97d
- verdict: land
- check: targeting_selection_spellcasting_smoke, thing_card_smoke, loot_dialog_smoke, unit_frame_smoke, inventory_smoke, badges_smoke, bottom_bars_smoke, client_bindings_smoke, follower_frames_smoke, first_press_smoke, key_hints_smoke, status_line_smoke, action_bar_smoke, client_settings_smoke, slot_panel_redesign_smoke, architecture_smoke, test_fact_owners.py, test_hud_style_contract.py
- source: <storage>/reviews/feat942-final-b1576e44a9.md
- recorded_by: unregistered
