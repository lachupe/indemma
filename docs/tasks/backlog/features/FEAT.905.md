---
id: "FEAT.905"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "UX & UI track"
verification: {"scenario": "dialog queries auto-refresh when stale, defer in combat, and produce zero visible Log lines"}
topic_plan: "self"
fast_check: "dialog_queries_smoke.gd and wave4_dialogs_smoke.gd"
deep_check: "landing gate (8/8 Godot smokes, 12/12 Python) + live check with People/News/RoomReader"
implementers: ["92f36bc5-a2f5-4678-a4f7-544817fe9a28", "UX & UI track"]
stage: "handed-over"
branch: "feat/dialog-query-contract-1229"
worktree: "mume3d"
stage_note: "Ready to land @ 3b49fdf309faa89fce7b7ce266ff64f97e208eef (no-bake)."
assignment: {"session": "92f36bc5-a2f5-4678-a4f7-544817fe9a28", "name": "UX & UI track", "machine": "archalpha", "worktree": "mume3d", "branch": "feat/dialog-query-contract-1229", "started": "2026-12-29T23:17:04Z"}
---

# FEAT.905 — Unified dialog query contract: automatic refresh, freshness/dedup, combat safety, and zero Log leakage
## Goal and scope

Request: "Put the refresh button on the tools bar, near the close button. Do refreshes automatically. Do not write output into the log. Invent and follow ONE system..." (the user, 2026-12-29; Branch 1 of `storage/ux-redesign/DESIGN.md`).
Outcome: Introduce `DialogQuery` and `DialogQueries` (session-scoped freshness/dedup/cooldown/combat-deferral/timeout/cancellation) and seal all remaining dialog Log-leakage paths (dialog echoes in `ConsolePanel`, silent `send_to_mume()` fallback in `Contexts`, explicit origin/reply ownership across `CommandSink`/`SessionController`/`SkillIntelState`/`TextReaderState`, `thing_card.gd` Whois, `character_sheet.gd` language list, `ground_loot.gd`/`examine_popup.gd`/`trade_windows.gd`/`comms_drawer.gd`).
Depends on: FEAT.899 (on `origin/main`).
Constraints: ADR 0595, ADR 0565, Godot 4.7.2 strict typing (`TypedRead`), zero exit leaks.

## Acceptance

- Dialog queries auto-refresh when missing/stale, deduplicate in-flight requests, enforce 2 s manual-refresh cooldown, defer during combat, and never auto-run consequential commands.
- Dialog queries (including command echoes and mixed terminal chunks) produce zero visible Log lines while keeping unrelated tells/combat/movement visible.
- `tests/dialog_queries_smoke.gd` and `tests/wave4_dialogs_smoke.gd` pass with zero leaks.

## Validation

- `rented.sh gate feat/dialog-query-contract-1229 --landing --add-test=dialog_queries_smoke.gd --add-test=wave4_dialogs_smoke.gd --add-test=dialog_transcript_smoke.gd --add-test=important_log_smoke.gd` PASSED (8/8 Godot smokes, 12/12 Python modules, `gdlint` 0, gate record on arch).
- Independent review `334dcc67` checked all fixes (`d5db5f7d6a` -> `46637bc49f` -> `3b49fdf309`).

## Decisions and evidence

- Design spec: `storage/ux-redesign/DESIGN.md` (Sections 3, 4, 8, 9 Branch 1).

## Handoff / resume

Updated: 2026-12-29 +01:00
Commit: `feat/dialog-query-contract-1229` @ `3b49fdf309faa89fce7b7ce266ff64f97e208eef`
Implemented: `DialogQuery`, `DialogQueries`, full Log-suppression audit, `tests/dialog_queries_smoke.gd`.
Validation: Landing gate PASSED (8/8 Godot smokes, 12/12 Python, gate record on arch).
Next action: Coordinator lands `feat/dialog-query-contract-1229` @ `3b49fdf309faa89fce7b7ce266ff64f97e208eef` (no-bake).
Blockers / unverified: none
