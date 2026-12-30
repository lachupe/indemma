---
id: "FEAT.906"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "UX & UI track"
verification: {"scenario": "People opens large with focused filter box, live-filters players, displays master-detail Whois card; Journal and Field share WindowShell with header-only Refresh"}
topic_plan: "self"
fast_check: "window_shell_smoke.gd and people_lookup_smoke.gd"
deep_check: "landing gate (12/12 Godot smokes, 12/12 Python) + live check of People/Whois/Journal/Field"
implementers: ["92f36bc5-a2f5-4678-a4f7-544817fe9a28", "UX & UI track"]
stage: "handed-over"
branch: "feat/window-shell-people-1229"
worktree: "mume3d"
stage_note: "Ready to land @ d44e2fd37aa25fccd26d00fc506a8e445cfdbe4c (no-bake; includes FEAT.905)."
assignment: {"session": "92f36bc5-a2f5-4678-a4f7-544817fe9a28", "name": "UX & UI track", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/window-shell-people-1229", "started": "2026-12-30T00:03:09Z"}
---

# FEAT.906 — Unified WindowShell anatomy and flagship People/Whois, Journal, Field redesign
## Goal and scope

Request: "Put the refresh button on the tools bar, near the close button... Invent and follow ONE system. Tabs are above, output is somewhere there, some options in the same place. Windows like whois are too small. To whois someone you need to click like 3 times. As soon as i click on whois, i want to land in a big window with my input cursor in a text field to type, field which filters the list of current players as i go." (the user, 2026-12-29; Branch 2 of `storage/ux-redesign/DESIGN.md`).
Outcome: Introduce `WindowShell` (5-region anatomy: title bar with neutral `↻`/`↺`/`×`, `TabBar`, controls strip, body single/master-detail, `WindowFoot` with `Gap` spacer), update `WindowPlace` min heights & right-anchored growth into `Hud.window_area()`, and rebuild `PeoplePage` (1-click large Workspace window with immediate focused live-filtering player search + master-detail Whois card + `#whois` command), `JournalPage`, and `FieldPage` inside `SkillIntelWindow`.
Depends on: FEAT.905 (`feat/dialog-query-contract-1229 @ 3b49fdf309`).
Constraints: ADR 0595, ADR 0491, Godot 4.7.2 strict typing, zero exit leaks, no raw `Color(...)`.

## Acceptance

- `WindowShell` enforces header-only `↻` Refresh beside `×` Close, `TabBar` below title, controls strip below tabs, generous body, and status footer.
- Clicking `People` (or `#whois` / `#whois Name`) opens a large Workspace window with cursor immediately in the name/filter box; typing live-filters online/nearby players with zero MUME commands; `↑`/`↓` + `Enter` or clicking a row shows the Whois card on the right; offline-name `Enter` still runs `whois <name>`.
- `Journal` and `Field` use `WindowShell` with zero body Refresh buttons and safe header refresh.

## Validation

- `rented.sh gate feat/window-shell-people-1229 --landing --add-test=window_shell_smoke.gd --add-test=people_lookup_smoke.gd --add-test=info_window_smoke.gd --add-test=wave4_dialogs_smoke.gd --add-test=window_place_popup_smoke.gd --add-test=window_frame_smoke.gd --add-test=comms_window_move_smoke.gd --add-test=dialog_queries_smoke.gd` PASSED (12/12 Godot smokes, 12/12 Python modules, `gdlint` 0, gate record on arch).
- Independent review `750ff54f` findings all resolved (`1ab5ff29d6` -> `d44e2fd37a`).

## Decisions and evidence

- Design spec: `storage/ux-redesign/DESIGN.md` (Sections 2, 5, 6, 8, 9 Branch 2).

## Handoff / resume

Updated: 2026-12-30 +01:00
Commit: `feat/window-shell-people-1229` @ `d44e2fd37aa25fccd26d00fc506a8e445cfdbe4c`
Implemented: `WindowShell`, `WindowPlace` sizing/right-anchored growth, unified `PeoplePage`, `JournalPage`, `FieldPage`, `#whois`, `window_shell_smoke.gd`, `people_lookup_smoke.gd`.
Validation: Landing gate PASSED (12/12 Godot smokes, 12/12 Python, gate record on arch).
Next action: Coordinator lands `feat/window-shell-people-1229` @ `d44e2fd37aa25fccd26d00fc506a8e445cfdbe4c` (no-bake; includes `FEAT.905` `3b49fdf309`).
Blockers / unverified: none
