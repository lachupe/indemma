---
id: "FEAT.364"
kind: "feature"
status: "open"
priority: "P2"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "feat/364-editor-commands@489aede4f"
stage_note: "landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.364 — Client language 1c: typed geometry-editor commands removed; #goto, #createticket, # for bare client words

Area: gameplay/input
Depends on: FEAT.371 (the prop editor split out first)
Owner: feat-364 session (laptop)

## Goal and scope

Spec: [docs/tasks/client-language/spec.md](../../client-language/spec.md). The geometry editor is retired (the user, 2026-11-27: "We retired the
editor, so all the m-commands may be removed"). Remove it as a typed and pointer tool only:

- The typed entry: `SessionController.setup_verbs()` (`session_controller.gd:906`), `GeometryEditor.takes()`
  (`geometry_editor.gd:390`), `must_hold()` (`:861`), the m-/s-verb refusal for unknown `m_`/`s_` words, the
  pointer editing, panel and `mhelp`; `docs/current/editor-commands.md`.
- Keep: `src/runtime/features/edit/` (`GeometryOps` is the shell route `tools/geo_tool.gd`, guarded by
  `tests/hand_edits_hold_smoke.gd`; `OverlayRelayout` and `DoorRebake` serve `overlay_document.gd`) and the prop
  editor `OverlayEditor` in `src/runtime/editor/` (kept; FEAT.371 splits it out first). Move `GeometryEditor.place_of` / `space_words` (used by
  `room_dossier.gd:403`, `map_explorer.gd:716`) out of the editor before deleting it.
- `mgoto ID` becomes `#goto ID` (view only, `navigator.gd`); `mrequest TEXT` becomes `#createticket TEXT` (the user:
  "It might be a bug, or just a request"; same outbox, `mapedit_request.gd`).
- Bare client words become `#` commands: `socials`, `collect`, `scouting`, `geometry` (goes with the editor),
  `goto`. `offline-step` and `offline-door` stay bare.

## Acceptance

- `mselect` (or any former m-/s-verb) typed in play is sent to MUME like any other word.
- `#goto ID` moves the view, `#createticket TEXT` files the request; `mgoto` and `mrequest` are not client words.
- `tools/geo_tool.gd` plan/apply still works; `geometry_ops_smoke` and `hand_edits_hold_smoke` stay green.
- No bare client word is left except `offline-step` and `offline-door` (a contract test lists the allowed ones).

## Validation

Smokes for the navigator, mapedit request and session verbs; `tools/quick_gate.sh`.

## Decisions and evidence

Editor scope corrected by Fable, 2026-11-27 (the drafts said delete both folders).

## Handoff / resume

Updated: 2026-11-27 (gated, ready to land AFTER FEAT.371: the branch is cut from feat/371-prop-editor-split)
Commit: 489aede4f on feat/364-editor-commands (3c0f5ab28 code+docs, cc1960d4c tests, then three mapedit_request_smoke fixes)
Implemented: the geometry editor's files (geometry_editor, _fields, _near, _pointer, clash/lost/portal marks, pointer_drop,
  review_views, editor_help, editor_extension; tools/editor_help.gd, tools/editor_move_probe.gd, docs/current/editor-commands.md)
  are deleted; the prop editor runs alone (no attach/extension hooks; its Save runs "save"). place_of/space_words are
  DrawnPlace (src/runtime/features/drawn_place.gd). SessionController has no line holding (submit_line gone; CommandRunner
  sends through run_line). `#goto ID`, `#createticket TEXT` (SessionController.create_ticket: room viewed, else the body's;
  same MapeditRequest outbox), `#socials`, `#collect`, `#scouting` are CommandRunner commands; ClientVerbs.ALLOWED holds
  only offline-door and offline-step (asserted on add; client_verbs_smoke checks the list and that former m-/s- words,
  mgoto, mrequest, socials, collect, scouting are sent to MUME). GeometryOps lost CALLER_VERBS, takes(), mhelp; geo_tool
  plan/apply unchanged. tests/test_prop_editor_split.py now forbids the deleted class names in src/ and tools/.
  Removed tests: review_views_smoke, editor_help_smoke; mgoto_smoke -> goto_smoke; room_moves_smoke and editor_smoke
  (both parked) cut to their non-geometry parts.
Validation (arch): plain tools/quick_gate.sh PASSED on 489aede4f, 20 of 20 tests + 89 python modules (log
  storage/tmp/indemma-gate-3174556). Named smokes green: client_verbs, mapedit_request, goto, geometry_ops, socials,
  collector, zone_scout, developer_words, discovery, overlay_relayout, panel_walk_description, containers,
  adopt_overlay, menu, shader_compile, architecture, geo_tool.
Next action: coordinator lands it after FEAT.371 (no bake: code, tests, docs).
Blockers / unverified: hand_edits_hold_smoke fails, PRE-EXISTING: the same two checks (bottom-of-the-well anchor 2122 vs
  2123; 15 shipped hand positions newly lost, Top of Lighthouse, Hidden Perch, Moria rooms) fail on origin/main
  c756b8052 (arch storage/jobs/feat364-main-hold.log) and on the FEAT.371 base 671f230da. architecture_allowlist counts for
  the shrunk editor_smoke/room_moves_smoke are above their need (a --freeze lowers them). No on-screen check.
