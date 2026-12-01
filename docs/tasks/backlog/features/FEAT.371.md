---
id: "FEAT.371"
kind: "feature"
status: "open"
priority: "P2"
area: "editor"
renamed_from: []
owner: "unassigned"
stage: "shots"
branch: "feat/371-prop-editor-split@671f230da"
stage_note: "landed 2026-11-27; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.371 — Prop editor (OverlayEditor) split out of the geometry editor and kept

Area: editor
Depends on: none; lands BEFORE FEAT.364 (which then deletes the geometry editor's side cleanly)
Owner: unassigned

## Goal and scope

The user, 2026-11-27: "The props editor shouldn't be fully deleted, i guess. Split it out and keep for now. It writes
to the overlay file, which is then just applied on top to each room, purely runtime, right?" (an earlier "Retire it
too" is withdrawn). Confirmed in the code: the full bake reads only the shipped layers, never the user's overlay
(`bake/steps/bake_load.gd:6`, `MapOverlay.DEFAULTS`); `data/world_overlay.json` is laid over the baked world when
the game loads. The one exception is the door re-bake of a hand edit (`edited_overlay`, `bake_load.gd:39-46`, FEAT.207).

The prop editor is `OverlayEditor` (`src/runtime/editor/overlay_editor.gd`, panel `editor_panel.gd`, Ctrl+Shift+E,
developer switch only): it moves, removes and adds props and moves a room's own spots, writing overlay entries with
provenance through `OverlayDocument`.

- Separate it from the geometry editor: its own files (own folder, e.g. `src/runtime/editor/props/`, or a clear
  name), no reference from the prop editor to `GeometryEditor`, `GeometryPointer`, `GeometryFields`,
  `GeometryNear`, `ReviewViews`, `ClashMarks`, `PointerDrop`, `PortalMarks` or `LostMarks`. Pieces both use
  (selection rings `selection_marker.gd`, `EditStep`, undo) stay shared under neutral names.
- `OverlayDocument` keeps save, recovery, dirty and confirm-discard; nothing there may need the geometry editor.
- The panel, menu (Developer › Edit the overlay, Developer › Overlay) and key keep working, still behind the
  developer switch. When FEAT.365 turns keys into bindings, its key becomes a binding to a command (`#window props`).
- Docs: `docs/current/editor-and-map-edits.md` names the prop editor and the geometry editor apart.

## Acceptance

- With the geometry editor's files removed in a scratch check (or after FEAT.364), the prop editor loads, edits,
  undoes and saves; `editor_smoke` (props part) stays green.
- An architecture rule (tests/architecture_allowlist.json or a contract test) forbids the prop editor's files from
  naming geometry-editor classes.

## Validation

`editor_smoke`, `containers_smoke`, `adopt_overlay_smoke`, `menu_smoke`; `tools/quick_gate.sh`.

## Decisions and evidence

Kept, not retired: the user, 2026-11-27. Runtime-only confirmed from `bake_load.gd:6`.

## Handoff / resume

Updated: 2026-11-27 (gated, ready to land)
Commit: 671f230da on feat/371-prop-editor-split (d70c5181f split, 175002d8c uid, 0602f2fcd attach order, 671f230da review row)
Implemented: `EditorExtension` (src/runtime/editor/editor_extension.gd) is the prop editor's only view of another tool;
  `OverlayEditor` and its panel live in src/runtime/editor/props/ and name no geometry class (tests/test_prop_editor_split.py);
  `GeometryEditor extends EditorExtension`, made and attached in `MapExplorer` before `setup_ui()` builds the panel (attach()
  after the panel is in the tree is a push_error: the panel would not show the tool); app code reads `app.geometry`.
Validation (arch): plain tools/quick_gate.sh PASSED on 671f230da, 7 of 7 tests + 73 python modules (log
  storage/tmp/indemma-gate-2432374); handover_check ok. Named smokes on 0602f2fcd: room_moves, containers, adopt_overlay,
  menu green. editor_smoke is disabled since 11-17 (returns before any check); in a scratch copy with it enabled it fails
  the same as on the pre-split commit 37b120fa8 (old "chest is built in the room" + script error), no new reds. Prop editor
  alone (scratch, attach line removed): containers and adopt_overlay pass every check (only a leak of the unattached
  GeometryEditor node, an artefact of the scratch edit); editor_smoke's props part reaches the same old chest failure.
Next action: coordinator lands it (no bake: code, tests, docs); then FEAT.364 deletes the geometry side.
Blockers / unverified: editor_smoke stays disabled and rotted (pre-existing, not this ticket); no on-screen check.
