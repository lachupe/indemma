---
id: "FIX.1130"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "386573bf0a47 2026-12-13"
asked_user: "2026-12-16 386573bf0a47 dc1ba0b02265e78f the user decided 2026-12-16: \"put all fixes and mapedits together to acceptance tool (board i guess), if there are rooms where I can see it\""
stage: "user"
---

# FIX.1130 — Client Settings UI: overlapping lines, stray footer help wall, offline-1 label, and class preset reset
## Goal and scope

The user, 2026-12-13, from their install `86c4c606` (local build, request `70ae4f2a654a62e5dee50b29583209e7`, Kizdin Crafts `1`), verbatim:
"Ehms, does not look like the designs. lines overlapping. What is this text down below? I tried resetting and importing the mage or warrior set and still get strange setting, but thats a different check. What is offline-1?"

Four concrete UX & UI defects in Settings › Client Settings (`src/runtime/hud/keys_dialog.gd`, `src/runtime/hud/keys_foot.gd`, `src/runtime/hud/settings_window.gd`, `src/runtime/hud/char_copy_reset_dialog.gd`, `src/runtime/hud/char_config_copy.gd`):
1. **Overlapping lines / broken layout vs approved Wave 1 design**: `SettingsWindow.add_page()` wraps `KeysDialog` inside a `ScrollContainer`, while `KeysDialog` lays out sub-tabs, filter/layer pills, `Tree`, `CodeEdit` editor, `KeysFoot`, and legacy `Rules files: Export / Reload / Reset all keys to shipped` footer inside the fixed workspace height (`SIDE_BY_SIDE = 720.0`), causing crushed/overlapping rows and text. Also verify the AI prompt / docs action placement and remove obsolete `Rules files:` / `Export` clutter that contradicted the approved Settings design.
2. **"What is this text down below?"**: `KeysFoot` (`src/runtime/hud/keys_foot.gd:62`) starts expanded (`set_open(true)`) at the bottom of `KeysDialog`, dumping a wall of fixed-input and mouse help text underneath the master-detail editor.
3. **"What is offline-1?"**: `KeysDialog.open()` (`keys_dialog.gd:276-277`) and `CharCopyResetDialog.open()` (`char_copy_reset_dialog.gd:77-80`) display the raw internal offline folder slug `engine.character.character` (`offline-1` from `ProfileStore.OFFLINE_PREFIX`) instead of the offline character's human-readable name.
4. **Mage / Warrior preset reset**: verify `CharConfigCopy.restart()` + `ConfigTree.start_character()` + `CommandRunner.restart_character()` when resetting/importing `mage` or `warrior` templates so the character actually receives the expected clean starter bindings/aliases/buttons without strange stale or malformed settings.

Picture: `<keep>/finds/request-pictures/70ae4f2a654a62e5dee50b29583209e7.webp` (note: request tool captures 3D view without HUD; reproduce by opening Settings › Client Settings in live Vulkan capture).

Fact and owner: not looked up (`tools/facts.py who keys_dialog`, `who config_tree`)

## Acceptance

- Settings › Client Settings matches the approved Westmarch master-detail design with zero overlapping text/lines at both 1280×800 and 1600×960.
- The stray bottom help wall (`KeysFoot`) is collapsed/removed from Client Settings (or moved where it does not crowd the rules workspace).
- Offline characters show their actual display name (never `offline-1`) in layer filter pills, `Save in:` picker, and `Copy / Reset Character`.
- Resetting to `Mage starter` or `Warrior starter` cleanly applies and displays the template's rules and reloads the UI immediately.

## Validation

`tools/quick_gate.sh`, targeted `settings_window_smoke` / `keys_dialog_smoke` / `char_copy_reset_smoke`, plus live Vulkan screenshots of Settings › Client Settings (Bindings, Aliases, Slots & Quick, and Copy / Reset dialog) visually inspected.

## Decisions and evidence

- 2026-12-13, UX & UI track (Neon): filed from the user's Cloudflare Worker request `70ae4f2a654a62e5dee50b29583209e7` (arrived `2026-12-13T01:07:38Z`, install `86c4c606`).

## Handoff / resume

Updated: 2026-12-13 CET (neon, UX & UI track)
Commit: branch `fix/1130-client-settings-ui` (Fixes: FIX.1130 + W2.5a)
Implemented: (1) Fixed `IoQueue` race condition in `ConfigTree._read()` (`text_at()` instead of `FileAccess.open()`), `ConfigTree.start_character()`, and `CharConfigCopy.restart()` (`IoQueue.settle()`), so Mage/Warrior template reset immediately loads clean starter rules; (2) Wired real profile display name (`MainMenu.display_name_of()` -> `CommandRunner.character_display_name` -> `KeysDialog.character_label` + `CharCopyResetDialog`), eliminating raw `offline-1` labels everywhere; (3) Fixed `SettingsWindow` left-rail group spacing, removed redundant `TabContainer` panel border and outer `ScrollContainer` around `Client Settings`, lowered `SIDE_BY_SIDE` to `600 px`, shortened tab 4 to `Gags & Marks`; (4) Collapsed `KeysFoot` by default in a clipped well, removed legacy `Rules files: Export` clutter, and added `W2.5a` `AI Setup & Convert…` primary button + `ClientDocsDialog` modal (`Copy AI Prompt & Docs` + `Save indemma-ai-guide.md…`).
Validation: `facts.py check` (329 rows, 0 problems), `char_copy_reset_smoke` (26/26), `settings_window_smoke` (46/46), `client_settings_smoke` (42/42), `keys_capture_smoke` (18/18), `client_manual_smoke` (60/60), `quick_gate.sh`, plus live Vulkan screenshots visually verified.
Next action: land `fix/1130-client-settings-ui` via Coordinator.
Blockers / unverified: none
