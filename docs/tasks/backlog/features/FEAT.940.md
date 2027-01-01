---
id: "FEAT.940"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Slot panel redesign"
verification: {"test": "slot_panel_redesign_smoke, action_bar_smoke, client_settings_smoke, slot_bindings_smoke, slot_switch_smoke, test_hud_style_contract"}
topic_plan: "self"
fast_check: "slot_panel_redesign_smoke, action_bar_smoke, client_settings_smoke"
deep_check: "quick_gate --landing"
review: {"reviewer": "indemma-reviewer-large", "model": "pro", "day": "2027-01-01", "sha": "b55ffbdfe202", "verdict": "land", "check": ["slot_panel_redesign_smoke", "action_bar_smoke", "client_settings_smoke", "architecture_smoke"], "source": "<storage>/reviews/feat940-final-b55ffbdfe2.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Slot panel redesign"]
stage: "handed-over"
branch: "feat/slot-panel-redesign"
worktree: "mume3d-slot-redesign"
stage_note: "Implemented SlotPopover, SlotIconPicker, HUD drag-and-drop, SlotMenu 1-24, WYSIWYG SlotsPage with editable Quick Actions, and RuleRows #quick filter. Independent review LAND on b55ffbdfe2 + quick_gate --landing PASSED (7/7 Godot, 22/22 Python)."
assignment: {"session": "Slot panel redesign", "name": "Slot panel redesign", "machine": "archalpha", "worktree": "mume3d-slot-redesign", "branch": "feat/slot-panel-redesign", "started": "2027-01-01T14:19:59Z"}
---

# FEAT.940 — Slot panel redesign: anchored slot popover, HUD drag-and-drop, and WYSIWYG Slots & Quick workbench
## Goal and scope

Request: The user, 2027-01-01: "Slot panel redesign. Go over the slot dialog. See how it opens up, what it does and how it works... Propose changes in both UX and UI." and "Ok, go on with the slots redesign. implement it."
Outcome: Implement a two-tier slot editing experience and action-bar ergonomics redesign:
1. Tier 1 anchored `SlotPopover` opened when clicking an empty HUD action-bar cell or right-clicking a filled cell (searchable Skills & Spells excluding passives, Aliases, Rule Switches, Command with visual Icon Grid picker and ask toggle, inline Key capture + explicit Unbind, Swap with..., Clear, Lock bar toggle, temporary-exchange Restore/Keep banner, and Manage all... jump to `SlotsPage`).
2. Direct drag-and-drop swapping/moving across all 24 HUD action-bar slots (1–6, 7–12, 13–24) with combat/lock safety guard, plus cross-row `ActionBar.swap_slots()`, `duplicate_slot()`, and `reset_defaults()`, and extending `SlotMenu` to cover Slots 1–24.
3. Redesigned Tier 2 `SlotsPage` workbench: WYSIWYG 24-slot grid (icons, keys, switch marks, temp-exchange mark, drag-and-drop reordering, row headings Main bar 1–12 / Extra row 13–24), live 42x42 cell preview, explicit slot Type selector (no silent skill-to-command degradation), searchable picker excluding passives, visual Icon Grid picker, multi-line `CodeEdit` command editor, inline key capture + explicit Unbind + Core/Char layer choice, Swap/Duplicate/Reset bar actions, and an editable Quick Actions manager (saved `#quick -room/-mob/-item` place rules + active session `#quick` buttons with Remove/Add).
4. Stop `#quick` rules from polluting the Actions tab (`RuleRows.tab_of()`).
Depends on: none
Constraints: ADR 0480 (3-level config files), ADR 0483 (all keys rebindable; slots bound via `#slot N`), ADR 0491 (windows keep room/controls clear), ui-style.md (palette tokens, spacing/type scales, no hover overrides, no colour literals, `test_hud_style_contract.py`).

Fact and owner: `hud.quick_buttons` (`src/runtime/hud/quick_buttons.gd:put`); new: `hud.action_slots` (`src/runtime/hud/action_bar.gd:swap_slots`, `src/runtime/hud/action_buttons.gd:put`)

## Acceptance

- Left-clicking an empty HUD action-bar cell or right-clicking a filled cell opens an anchored `SlotPopover` above the cell instead of opening `SettingsWindow`; clicking `Manage all…` opens `Settings › Client Settings › Slots & Quick` on that slot.
- Dragging a filled HUD action-bar cell onto another cell swaps or moves across all 24 slots (1–24); dragging is disabled when locked or in active combat.
- `SlotMenu` (Skills/Guild right-click) covers Slots 1–24.
- `SlotsPage` renders a WYSIWYG 24-slot grid (icons, keys, switch marks, drag-and-drop swap), explicit Type selector without silent skill degradation, searchable pickers excluding passive skills, visual icon grid picker, explicit key Unbind, and an editable Quick Actions section for saved `#quick` place rules and active session buttons.
- `#quick` rules no longer appear in the Actions tab.

## Validation

- `tests/slot_panel_redesign_smoke.gd`
- `tests/action_bar_smoke.gd`
- `tests/client_settings_smoke.gd`
- `tests/slot_bindings_smoke.gd`
- `tests/slot_switch_smoke.gd`
- `tests/test_hud_style_contract.py`
- `tools/quick_gate.sh --landing`

## Decisions and evidence

- Design study prepared 2027-01-01; user approved implementation ("Ok, go on with the slots redesign. implement it.").

## Handoff / resume

Updated: 2027-01-01 CET
Commit: in progress on `feat/slot-panel-redesign`
Implemented: pending
Validation: pending
Next action: implement Tier 1 SlotPopover, HUD drag-and-drop, Tier 2 SlotsPage workbench, and smoke tests
Blockers / unverified: none

## Independent review 2027-01-01 · b55ffbdfe202 · indemma-reviewer-large

- reviewer: indemma-reviewer-large
- model: pro
- day: 2027-01-01
- sha: b55ffbdfe202
- verdict: land
- check: slot_panel_redesign_smoke, action_bar_smoke, client_settings_smoke, architecture_smoke
- source: <storage>/reviews/feat940-final-b55ffbdfe2.md
- recorded_by: unregistered
