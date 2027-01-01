---
id: "FEAT.948"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Client Settings tabs redesign"
requests: ["FEAT.940"]
verification: {"test": "client_settings_redesign_smoke, client_settings_smoke, rule_editor_smoke, keymap_overlay_smoke, test_hud_style_contract, test_hud_window_rules"}
topic_plan: "self"
fast_check: "client_settings_redesign_smoke, client_settings_smoke, rule_editor_smoke, keymap_overlay_smoke"
deep_check: "quick_gate --landing"
review: {"reviewer": "indemma-reviewer-large (pro)", "day": "2027-01-02", "sha": "6a47faf489dd", "verdict": "land", "check": ["client_settings_redesign_smoke", "client_settings_smoke", "rule_editor_smoke", "keys_capture_smoke", "keymap_overlay_smoke", "input_layer_smoke", "window_frame_smoke", "architecture_smoke", "test_hud_window_rules.py", "test_hud_style_contract.py", "test_no_key_table.py"], "source": "storage/reviews/feat948-final-6a47faf489.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Client Settings tabs redesign"]
stage: "handed-over"
branch: "feat/client-settings-tabs-redesign@6a47faf489dd807107cab203078ac40d1840bc85"
worktree: "mume3d-client-settings-redesign"
stage_note: "All 5 Client Settings tabs redesigned; ADR 0521 LAND on 6a47faf489; --landing gate 21/22 Godot + 33/33 Python (only red: pre-existing origin/main old_kit_smoke room 101801)"
assignment: {"session": "Client Settings tabs redesign", "name": "Client Settings tabs redesign", "machine": "archalpha", "worktree": "mume3d-client-settings-redesign", "branch": "feat/client-settings-tabs-redesign@6a47faf489dd807107cab203078ac40d1840bc85", "started": "2027-01-01T23:34:15Z"}
---

# FEAT.948 — Client Settings tabs redesign (Line Rules, Actions, Aliases, Variables & Lists, Bindings, Keymap, Footer)
## Goal and scope

Request: The user (2027-01-01): "Follow up on the aliases, bindings etc etc dialogs as next. Write down usecases, see if they are all covered well. Propose changes in both UX and UI. Write a study document where you explain, why this or the other change make the most sense." and "Go on, do the studies". User Q4 decision (2027-01-01): keep Client Settings embedded inside `SettingsWindow` (accessed via Settings menu; no separate standalone window and no `Ctrl+Shift+Esc` shortcut; right-click filled / left-click empty slot keeps `SlotPopover` + `Manage all...`), auto-collapsing the Settings rail on narrow widths so Master-Detail stays side-by-side.
Outcome: Redesign the Client Settings tabs inside `SettingsWindow` (`KeysDialog`, `RuleRows`, `KeymapOverlay`, `SetupPage`, `CharCopyResetDialog`, `LogSettingsDialog` / `LogRulesTable`):
1. `RuleRows` moves `#list` out of `Actions` into `Variables & Lists` (`"vars"`), keeping `Actions` strictly `#action` only.
2. `SettingsWindow` auto-collapses its 160 px Settings rail into its top `CategorySelector` when `CLIENT` is active and width < 960 px so Master-Detail stays side-by-side.
3. Unified `Line Rules` tab (`#gag`, `#level 0-10`, `#mark`, `#reaction`) with filter chips, structured visual editor, and live sample-line tester; `LogSettingsDialog` links cleanly to `Client Settings > Line Rules` while preserving ADR 0571 and right-click `LineFateDialog`.
4. `Actions` tab adds dedicated `Label` field, `Start enabled` toggle, live sample-line pattern tester (`$1..$9`, `&1..&9`), and `Put switch on Slot...`; `Aliases` adds live expansion preview, usage back-links, and `Assign to Slot...` / `Bind Key...`; cross-tab `Duplicate`, `Move to Core / Character`, and dirty-state guard strip.
5. `Variables & Lists` tab adds saved vs. live value clarity (`Session only` option), collapsible Built-in & Live Variables reference (`$target`, `$selected`, `$selected_kind`, `$door`, `$effort`, `$cast_effort`, `$tell`, `$tellers`, `$me`, `$follower`, `$gmcp.*`, `$map.door.*`), and `#list` cycle-list editor.
6. `Bindings` tab stops `Press...` from silently auto-saving, adds `Combo...` capture, `Physical` checkbox, `Mouse / World` builder, human-readable Context dropdown, resolved `#slot N -> Name` display, clear `Reset to built-in` vs `Disable key`, and two-way `KeymapOverlay` linking (clicking a key jumps to editing/binding it in `Bindings`).
7. Footer & setup cleanup: replace `"Use Azazello's"` with `"Use starter setup"` (ADR 0480), add `"Also copy action bar slots"` option to `CharCopyResetDialog`, and consolidate footer with **Files & Includes** + **Profiles, Import & Reset**.
Pure runtime/HUD GDScript + tests; zero map bake.
Depends on: FEAT.940, FEAT.942
Constraints: ADR 0480 (one tab a kind, generic starters), ADR 0483 (rebindable bindings), ADR 0491 (windows fit content, stay right of Room Info), ADR 0556 (`Physical` keys), ADR 0571 (Log quick options first, line rules last), ADR 0598 (two-key combos).

Fact and owner: `hud.action_slots` (`src/runtime/hud/action_bar.gd:swap_slots`) and `hud.selection` (`src/runtime/world/target_state.gd:select_thing`); no new map/bake facts.

## Acceptance

- ticket-1: `RuleRows` routes `#list` to `Variables & Lists` (`"vars"`) and keeps `Actions` strictly `#action`; `SettingsWindow` auto-collapses the Settings rail into `CategorySelector` when `CLIENT` is active and width < 960 px.
- ticket-2: `Line Rules` tab visually edits `#gag`, `#level`, `#mark`, and `#reaction` with type filter chips and a live sample-line match tester; `LogSettingsDialog` provides a clean jump to `Client Settings > Line Rules`.
- ticket-3: `Actions` has a separate `Label` field, `Start enabled` toggle, live sample-line pattern tester (`$1..$9`/`&1..&9`), and `Put switch on Slot...`; `Aliases` has live expansion preview, usage back-links, and `Assign to Slot...` / `Bind Key...`; all rule tabs support `Duplicate`, `Move to Core/Character`, and a dirty-state guard on row/tab switches.
- ticket-4: `Variables & Lists` displays saved vs. live state (`Session only` option), collapsible Built-in & Live Variables reference, and structured `#list` editing.
- ticket-5: `Bindings` `Press...` fills without silently auto-saving; `Combo...`, `Physical`, `Mouse / World`, human-readable Context labels, resolved `#slot N -> Name`, and separated `Reset to built-in` vs `Disable key` work; `KeymapOverlay` links two-way to `Bindings`.
- ticket-6: `SetupPage` uses `"Use starter setup"` (no `"Azazello"`), `CharCopyResetDialog` supports `"Also copy action bar slots"`, and `KeysDialog` footer exposes Files & Includes + Profiles, Import & Reset cleanly.

## Validation

- `client_settings_redesign_smoke`
- `client_settings_smoke`
- `rule_editor_smoke`
- `keymap_overlay_smoke`
- `tests/test_hud_style_contract.py`
- `tests/test_hud_window_rules.py`
- `quick_gate.sh --landing --add-test=client_settings_redesign_smoke`

## Decisions and evidence

- User Q4 (2027-01-01): Keep Client Settings embedded in `SettingsWindow` (no separate standalone window, no `Ctrl+Shift+Esc` shortcut); auto-collapse the Settings rail cleanly on narrow widths for Master-Detail room.

## Handoff / resume

Updated: 2027-01-01
Commit: pending
Implemented: ticket created and routed; starting worktree setup.
Validation: pending
Next action: create `mume3d-client-settings-redesign` worktree and implement Track 2.
Blockers / unverified: none

## Independent review 2027-01-02 · 6a47faf489dd · indemma-reviewer-large (pro)

- reviewer: indemma-reviewer-large (pro)
- day: 2027-01-02
- sha: 6a47faf489dd
- verdict: land
- check: client_settings_redesign_smoke, client_settings_smoke, rule_editor_smoke, keys_capture_smoke, keymap_overlay_smoke, input_layer_smoke, window_frame_smoke, architecture_smoke, test_hud_window_rules.py, test_hud_style_contract.py, test_no_key_table.py
- source: storage/reviews/feat948-final-6a47faf489.md
- recorded_by: unregistered
