---
id: "FIX.1122"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "aba1ac604d4f 2026-12-12"
closed: "2026-12-16"
---

# FIX.1122 — Settings: the keys section kept nothing after FIX.1113; settings_sections_smoke red on land/v021
## Goal and scope

settings_sections_smoke "keys keeps something" red on land/v021 dba8cb4c3e (blocks the v0.2.1 gate). Owned paths:
src/runtime/app/explorer_root.gd (the settings sections), src/runtime/app/main_menu.gd, src/runtime/app/map_explorer.gd.

Fact and owner: settings.store (Settings sections, ExplorerRoot.register_settings).

## Acceptance

- Every registered settings section keeps something; no section exists only as a start-up hook.
- The key layers are laid once the user settings are restored, as before.

## Validation

settings_sections_smoke, menu_smoke, key_hints_smoke, profiles_smoke; quick_gate.

## Decisions and evidence

FIX.1113 (0f4007869b, ADR 0338) removed the key presets and MainMenu.load_keys(); the "keys" section kept nothing
(key_settings() returned {}) and its restore only called load_key_layers(). A section that keeps nothing is no setting:
the section and key_settings() are deleted, and MapExplorer lays the key layers right after Settings.restore(USER).

## Handoff / resume

Updated: 2026-12-12
Implemented: as above.
Validation: see the PLEASE LAND.
Next action: hand over.
Blockers / unverified: none.

### Closed 2026-12-16
Closed on the user, 2026-12-16: "Yes, do as you said, close and put stuff on acceptance tab." Nothing to see in the game (test, tool or absorbed); see storage/branch-review-1216/topics-audit.md.
