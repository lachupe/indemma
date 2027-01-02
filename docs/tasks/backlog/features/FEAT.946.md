---
id: "FEAT.946"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Client Settings redesign"
verification: {"test": "client_settings_redesign_smoke, client_settings_smoke, keys_capture_smoke, rule_editor_smoke, settings_window_smoke, log_settings_smoke, keymap_overlay_smoke, slot_panel_redesign_smoke, test_hud_style_contract, test_hud_window_rules"}
topic_plan: "self"
fast_check: "client_settings_redesign_smoke, client_settings_smoke, keys_capture_smoke, settings_window_smoke"
deep_check: "quick_gate --landing"
review: {"reviewer": "indemma-reviewer-large (pro)", "day": "2027-01-02", "sha": "5e085f2b7103", "verdict": "land", "check": ["test_hud_window_rules.py"], "source": "<storage>/reviews/feat-946-final-5e085f2b71.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Client Settings redesign", "Client settings redesign", "bf8736aa-757a-4f89-aa34-e73351f72e9b"]
stage: "handed-over"
branch: "feat/client-settings-redesign@3f92ad611009a433a8cfe78c337d62f4cd1db85f"
worktree: "mume3d-client-settings"
stage_note: "Redesigned Client Settings into promoted Settings rail pages + embedded Log & Transcript (ADR 0622), safe key/combo/mouse capture, global/hold/release mouse upgrades, live slot_owner/built-in override warnings, #/$ autocomplete + inline ? help, wide Settings/KeymapOverlay bounds, and integrated the 6 approved FEAT.948 UX conveniences on top of FEAT.940 + FEAT.942. Independent LAND review on 5e085f2b71; merged main (f982487dbd) -> 3f92ad6110; landing gate 22/23 Godot + 26/26 Python passed (only red: pre-existing origin/main old_kit_smoke room 101801)."
assignment: {"session": "bf8736aa-757a-4f89-aa34-e73351f72e9b", "name": "Client Settings redesign", "machine": "archalpha", "worktree": "mume3d-client-settings", "branch": "feat/client-settings-redesign@3f92ad611009a433a8cfe78c337d62f4cd1db85f", "started": "2027-01-02T01:35:16Z"}
---

# FEAT.946 — Client settings redesign: unified Settings rail, safe key/combo/mouse capture, structured rule editors, and Files & Setup
## Goal and scope

Request: The user, 2027-01-01: "Similarly as redesign of the slot panel, review, simplify and redesign the Aliases, bindings, keys etc etc Client settings in the settings menu and in general... Propose changes, fixes. Propose complete new design of the settings editor." Follow-ups: "can capture process combos like W+E? while keeping W / Can they process onpreess and on release?", "Ok, but make sure different types of binds available in console are also doable in UI", "I would prefer to have more mouse support, scroll, different mouse buttons etc", "Do we have warnings for overriding existing key?" User approved the complete design document (`client_settings_redesign.md`).
Outcome:
1. Promote Client Settings sections directly into `SettingsWindow`'s left rail under a **Controls & Client** group (`Mouse & Controls`, `Keymap & Bindings`, `Slots & Quick`, `Aliases`, `Actions & Events`, `Gags, Marks & Reactions`, `Variables`, `Files & Setup`) and bring the orphaned `Log & Transcript` page into `SettingsWindow` under `Look`, removing the 3-level horizontal squeeze and redundant chrome.
2. Upgrade mouse & binding engine support in `InputBindings` and `CommandRunner`: allow `global:` context on non-left/right mouse buttons (`Middle`, `Mouse 4`, `Mouse 5`) and modified wheel/mouse inputs so they fire over HUD panels; allow `press:`/`release:`/`hold:` on non-wheel mouse buttons; allow `Double` on `Mouse 4`/`Mouse 5`; add `Wheel Left` and `Wheel Right` tiles and `core` custom markers to `KeymapOverlay` plus click-to-edit routing to the picked key.
3. Build shared, safe input and editor components: `KeyCaptureControl` (finalizes on key-up so single keys, bare modifiers, and two-key combos like `W+E` capture cleanly; `Esc` cancels with an explicit `Bind Esc` option; clicking outside cancels instead of binding `Mouse Left`; dedicated `Record Mouse Pad` for clicks/double-clicks/scroll wheels with modifiers; explicit `By position (Physical)` toggle; structured `Target (on mob/player/item/door/room)` picker; never auto-saves on capture) and `CommandCodeBox` (expanding multi-line `CodeEdit` with clickable variable chips, `#command` insert menu, autocomplete, and live syntax check).
4. Replace `KeysDialog`'s prose-heavy monolith and `KeysFoot` with clean, structured editors for every verb (`#bind` + `#list` with live `slot_of()` conflict/override/built-in/shadow/combo warnings; `#alias` with live expansion preview; `#action` + `#event` with separate Label/Enabled fields, `EventNames` picker, and live `LineFates` pattern tester; unified `Gags, Marks & Reactions` showing `My rules` first and `Built-in reactions (290)` on demand with structured Gag/Level/Mark/Reaction controls and replacing the duplicate `LogRulesTable` in `LogSettingsDialog` with a compact summary + jump link; `Variables` separating Saved defaults vs. Live session values + built-in reference strip; `Files & Setup` unifying active file stack, `#include` manager, Reload, Copy/Starter/Backups via `RulesChoice`, Reset bindings, AI Convert launcher, Export, and Scripts status).
5. Preserve `FEAT.940`'s `SlotsPage` and `SlotPopover` intact inside `Slots & Quick` without the redundant legacy footer.
Depends on: FEAT.940 (`feat/slot-panel-redesign` @ `b55ffbdfe2`)
Constraints: ADR 0165 (rules files alongside rules), ADR 0480 (3-level config files, in-place edits preserving comments/sections), ADR 0483 & 0598 (every key rebindable, combos fire on release of first key let go, combo keys warn), ADR 0491 (windows stay clear of Avatar/Room Info/Log/bottom bars), ADR 0571 (Log gear quick popover + Log & Transcript full dialog), `docs/current/ui-style.md` & `tests/test_hud_style_contract.py`, `docs/current/gdscript-style.md` (zero comments in code, strict typing).

Fact and owner: `input.binding` (`src/runtime/hud/key_presses.gd:press`, `src/runtime/hud/input_bindings.gd`), `log.line_fate` (`src/runtime/session/line_fates.gd:LineFates`), `hud.action_slots` (`src/runtime/hud/action_bar.gd:swap_slots`)

## Acceptance

- `SettingsWindow` promotes Client Settings categories into its left rail under **Controls & Client** (`Mouse & Controls`, `Keymap & Bindings`, `Slots & Quick`, `Aliases`, `Actions & Events`, `Gags, Marks & Reactions`, `Variables`, `Files & Setup`) and includes `Log & Transcript` under `Look`; `KeysFoot` prose wall and nested outer scrolling around `MasterDetail` are removed.
- Safe key, combo, and mouse capture works without trapping Escape or clicks: `Esc` cancels capture, `Bind Esc` binds Escape explicitly, holding a key and tapping another records a 2-key combo (`W+E`) while keeping the first key bound, tapping a bare modifier captures it, `By position` toggles `Physical`, and `Mouse / Click` mode supports a dedicated `Record Mouse Pad` plus structured controls for all 9 mouse buttons/wheels, modifiers, `Double`, and `on mob/player/item/door/room` targets.
- Live pre-save conflict & override warnings via `InputBindings.slot_of()` warn before overriding built-in keys, user keys (including `Auto`/`press:`/`hold:` slot collisions), Character shadowing Core, and combo on-release shifts; capture never auto-saves.
- Engine mouse upgrades work end to end: `global:` binds on `Middle`, `Mouse 4`, `Mouse 5`, and modified wheel/mouse inputs fire over HUD panels; `press:`/`release:`/`hold:` work on non-wheel mouse buttons; `Double` works on `Mouse 4`/`Mouse 5`; `KeymapOverlay` shows `Wheel Left`/`Wheel Right`, marks `core` custom bindings, and jumps to the picked key on Edit.
- Every client rule verb (`#bind`, `#list`, `#alias`, `#action`, `#event`, `#gag`, `#level`, `#mark`, `#reaction`, `#var`, `#include`, `#export`) has a structured UI: `Actions & Events` separates Label/Enabled/Pattern or Event picker and includes a live `LineFates` pattern tester; `Aliases` includes a live expansion preview; `Gags, Marks & Reactions` shows `My rules` first and `Built-in reactions (290)` behind a filter with structured Gag/Level/Mark/Reaction controls; `Variables` splits Saved defaults vs. Live session values; `Files & Setup` manages `#include`, Reload, Export, Copy/Starter/Backups, Reset bindings, and AI Convert.
- `LogSettingsDialog` keeps the Log gear quick popover and `Edit Line Fate…` workflow (ADR 0571) while linking to the unified `Gags, Marks & Reactions` view.

## Validation

- `tests/client_settings_redesign_smoke.gd`
- `tests/client_settings_smoke.gd`
- `tests/keys_capture_smoke.gd`
- `tests/rule_editor_smoke.gd`
- `tests/settings_window_smoke.gd`
- `tests/log_settings_smoke.gd`
- `tests/keymap_overlay_smoke.gd`
- `tests/slot_panel_redesign_smoke.gd`
- `tests/test_hud_style_contract.py`
- `tests/test_hud_window_rules.py`
- `tools/quick_gate.sh --landing`

## Decisions and evidence

- Design proposal (`client_settings_redesign.md`) reviewed and approved by the user on 2027-01-01 (Option A across all four design calls, full console `#bind` parity, expanded mouse/scroll support, and live pre-save override warnings).

## Handoff / resume

Updated: 2027-01-01 CET
Commit: in progress on `feat/client-settings-redesign`
Implemented: pending
Validation: pending
Next action: implement engine mouse upgrades, shared capture/code-box controls, redesigned Settings rail and Client editors, and smoke tests
Blockers / unverified: none

## Independent review 2027-01-02 · fda7609f2ed6 · indemma-reviewer-large

- reviewer: indemma-reviewer-large
- model: pro
- day: 2027-01-02
- sha: fda7609f2ed6
- verdict: land
- check: test_hud_window_rules.py
- source: <storage>/reviews/feat-946-land-review.md
- recorded_by: unregistered

## Independent review 2027-01-02 · 5e085f2b7103 · indemma-reviewer-large (pro)

- reviewer: indemma-reviewer-large (pro)
- day: 2027-01-02
- sha: 5e085f2b7103
- verdict: land
- check: test_hud_window_rules.py
- source: <storage>/reviews/feat-946-final-5e085f2b71.md
- recorded_by: unregistered
