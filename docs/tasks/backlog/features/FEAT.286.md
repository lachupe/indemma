---
id: "FEAT.286"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.286 — Retire the live map editor: map edits only through in-game requests and offline layout files
## Goal and scope

The user, 2026-11-15: "I would retire the whole map editor as a whole for now. Only rely on mrequests and offline baking
and editing." The user does not use the in-game editor; every map change today arrives as a map-edit request (the
in-game "report a map edit" button, `src/runtime/features/edit/mapedit_request.gd`, filed as a MAPEDIT ticket) and is
done offline in hand layout files (`tools/place_by_hand/*.json`, `data/overlays/layout_hand.json`) and the bake.

What a player sees after this: no editor panel, no geometry or overlay editing in the game; the request button stays and
files requests as today.

Expected paths (about 6,200 lines in `src/runtime/editor/` plus `src/runtime/features/edit/`): `editor_panel.gd`,
`geometry_editor.gd` and its helpers, `overlay_editor.gd`, `overlay_relayout.gd`, the edit steps and ops in
`features/edit/` except what the request needs, their menu and key bindings, their tests and help. Check first what of
it the request, the review views (`review_views.gd`, `clash_marks.gd`, `lost_marks.gd`, `portal_marks.gd`) and the
acceptance/verify tools still read, and keep only that.

## Acceptance

- The map-edit request button works as today and files the same request record.
- No code path in the game writes an overlay or layout file.
- The deleted paths are forbidden by an architecture check (the editor classes cannot come back).
- Tests that only exercised the editor are removed, not repaired (the user's rule for outdated tests).

## Validation

`tools/quick_gate.sh`; one request filed from a headless run to prove the button's path.

## Decisions and evidence

- Closed 2026-11-29. The user, after the Codex review of the props editor: "Keep the props editor, retire geometry
  editor and all the geometry editing commands. I think we already did?" Yes: FEAT.364 (2026-11-27) retired the
  in-game geometry editor and its m- and s- words. What is left stays on purpose:
  - the props editor (`src/runtime/editor/props/`), with its save path (`overlay_relayout.gd`, `door_rebake.gd`);
  - GeometryOps and `ops_*.gd`, which the offline `tools/geo_tool.gd` drives, the offline editing route;
  - `#createticket` (mapedit_request.gd).
  Small fixes to the props editor: FEAT.403.

- The user, 2026-11-15 (special models session): retire the whole editor "for now"; keep requests and offline work.
- Not this ticket's: the check that warns when a room moved by a hand layout file no longer fits its model (FEAT.287).

## Handoff / resume

Updated: 2026-11-15 (Europe/Berlin)
Commit: docs only (branch docs/socket-gem)
Implemented: nothing; ticket only
Next action: the coordinator schedules it (not part of the special models topic)
Blockers / unverified: which review views the verify/acceptance tools still need
