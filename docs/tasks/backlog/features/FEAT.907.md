---
id: "FEAT.907"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "UX & UI track"
verification: {"scenario": "all 8 utility and reader windows share WindowShell anatomy with neutral header Refresh beside Close, zero body Refresh, and DialogQueries freshness"}
topic_plan: "self"
fast_check: "unified_windows_smoke.gd across all 8 migrated windows"
deep_check: "landing gate (16/16 Godot smokes, 12/12 Python) + visual check of People/Whois and News"
implementers: ["92f36bc5-a2f5-4678-a4f7-544817fe9a28", "UX & UI track"]
stage: "handed-over"
branch: "feat/unified-reader-and-utility-windows-1229"
worktree: "mume3d"
stage_note: "Ready to land @ 921f30d98c748296b8067c8696fd675d5f95da0c (no-bake; includes FEAT.905 + FEAT.906)."
assignment: {"session": "92f36bc5-a2f5-4678-a4f7-544817fe9a28", "name": "UX & UI track", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/unified-reader-and-utility-windows-1229", "started": "2026-12-30T00:37:06Z"}
---

# FEAT.907 — Align sibling reader and utility windows to unified WindowShell
## Goal and scope

Request: "Invent and follow ONE system. Tabs are above, output is somewhere there, some options in the same place... Put the refresh button on the tools bar, near the close button. Do refreshes automatically. Do not write output into the log." (the user, 2026-12-29; Branch 3 of `storage/ux-redesign/DESIGN.md`).
Outcome: Align all 7 sibling reader and utility windows (`GlobalReaderWindow`, `RoomReaderWindow`, `TrophiesWindow`, `SkillsWindow`, `CharacterSheetWindow`, `GroupWindow`, `CommsDrawer`) to the unified `WindowShell` anatomy and `DialogQueries` freshness/quiet-query contract, plus add `tests/unified_windows_smoke.gd` verifying the shell contract across all 8 migrated windows.
Depends on: FEAT.906 (`feat/window-shell-people-1229 @ d44e2fd37a`).
Constraints: ADR 0595, ADR 0491, Godot 4.7.2 strict typing, zero exit leaks, no raw `Color(...)`.

## Acceptance

- All 8 windows (`SkillIntelWindow`, `GlobalReaderWindow`, `RoomReaderWindow`, `TrophiesWindow`, `SkillsWindow`, `CharacterSheetWindow`, `GroupWindow`, `CommsDrawer`) share one header with neutral `↻` Refresh beside `×` Close, zero body Refresh buttons, and consistent TabBar / controls / body / footer anatomy.
- `GlobalReaderWindow` uses a real `TabBar` (`News | Justice | FAQ | Help | Maps | Weather | Viewed` with `War`, `Conquerors`, `Warlords`, `Explorers`) and moves `Next unread` / `Catch up` into the controls strip; `RoomReaderWindow` auto-loads on open.
- `tests/unified_windows_smoke.gd` and all sibling window smokes pass.

## Validation

- `rented.sh gate feat/unified-reader-and-utility-windows-1229 --landing --add-test=unified_windows_smoke.gd --add-test=wave4_dialogs_smoke.gd --add-test=trade_windows_smoke.gd --add-test=skills_window_smoke.gd --add-test=group_window_smoke.gd --add-test=comms_look_smoke.gd --add-test=comms_pin_smoke.gd --add-test=window_frame_smoke.gd --add-test=window_shell_smoke.gd --add-test=people_lookup_smoke.gd --add-test=dialog_queries_smoke.gd` PASSED (16/16 Godot smokes, 12/12 Python modules, `gdlint` 0, gate record on arch).
- Independent review `b0be9cd0` findings all resolved (`6aa719b4ba` -> `921f30d98c`).

## Decisions and evidence

- Design spec: `storage/ux-redesign/DESIGN.md` (Sections 2, 7, 8, 9 Branch 3).

## Handoff / resume

Updated: 2026-12-30 +01:00
Commit: `feat/unified-reader-and-utility-windows-1229` @ `921f30d98c748296b8067c8696fd675d5f95da0c`
Implemented: Migrated `GlobalReaderWindow`, `RoomReaderWindow`, `TrophiesWindow`, `SkillsWindow`, `CharacterSheetWindow`, `GroupWindow`, `CommsDrawer` to unified `WindowShell` + `DialogQueries`; added `tests/unified_windows_smoke.gd`.
Validation: Landing gate PASSED (16/16 Godot smokes, 12/12 Python, gate record on arch).
Next action: Coordinator lands `feat/unified-reader-and-utility-windows-1229` @ `921f30d98c748296b8067c8696fd675d5f95da0c` (no-bake; includes `FEAT.905` + `FEAT.906`).
Blockers / unverified: none
