---
id: "FEAT.84"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.84"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.84 — Map editor: Portals you see and drag; smerge and ssplit
## Goal and scope

FEAT.76 Q27/Q28 on the ADR 0002 model (after FEAT.83). Select a space or a room in one: its Portals show as markers you drag, stretch and restyle (icon, size); the room menu and the Spaces panel list them with "go to". `smerge A B`: B's members join A with their arrangement, B and its Portals go. `ssplit`: the selection leaves as a new space of the same kind keeping its arrangement, Portals placed automatically where exits lead in, then shown for adjusting. Adding a room linked to a space pulls it in; taking a room out puts it back in the world; Portals follow automatically unless placed by hand.

## Acceptance

- `smerge A B`: B's rooms join A standing where they stood, A's rooms stay, B goes with its Portals; `ssplit`: the
  selection leaves as a new space of the same family and display, standing where it stood, its Portals derived and
  shown; neither changes the shipped map (space_dump --all/--nodes/--walker/--discovery and room_fingerprint, 0
  differences).
- The user's rule (decision A) for every space these verbs make or keep: the seed room may be deleted, removed or moved
  right after, every other room staying where it stood (tests/space_verbs_smoke.gd).
- `sfront`, `sportal` (list, select, restyle), the Portal marks and the front Portal's stretch handles, the Spaces
  panel's Portal list with go to, the room menu's Portals.

## Validation

tools/quick_gate.sh space_verbs_smoke space_portals_smoke editor_smoke geometry_ops_smoke room_moves_smoke
review_views_smoke mapedit_request_smoke layout_pipeline_smoke architecture_smoke portal_drawing_smoke; the proof
(space_dump --all/--nodes/--walker/--discovery and room_fingerprint --against a dump on the base). The pointer (marks,
stretch handles, the Portal list) is not exercised by a test beyond the panel's buttons; a look in the editor is left.

## Decisions and evidence

- smerge carries B's rooms over at the cells they have in B with no z shift: both frames put storey 0 at its rooms' own
  MMapper cells (LayoutPlacement.lay_out()), so DESIGN 2.9's "plus the z difference of the two bases" is already in the
  cells; a room A's own layout would stand elsewhere is pinned as its `local`, a hand's place in B is reframed to A.
- Another way's Portal (not the front) is selected and restyled (sportal: look, icon, model, size, sink, the hand's
  `entrances`). Since FEAT.83 step 8 (2026-10-23, branch editor/toolkit) it is also moved and turned: with it
  selected the steps, ssetx/ssety/sset and sface write the hand entrance's `at` (cells of the frame the model stands
  in) and `facing`; SpaceEntries.place_side_doors() carries them to the door (`hand_at`, `hand_facing`), list_portals()
  to the Portal's `at` and `facing`, and LocalSpaceRoot.side_door_stand() stands and turns the model there. An entrance
  with only those is display "rule" (the rules' model, placed), new in OverlaySchema.ENTRANCE_DISPLAYS; schema 4 keeps
  them in the way's Portal with no `look`. ssize is refused for it (sportal size). Only a model moves; the rules' cell
  for it stays taken. Not built: dragging it with the pointer. Tested in space_verbs_smoke (fronts_and_portals).
- sfront keeps a front Portal a hand placed (absolute `cell_at`); one the layout fits follows the new way.

## Handoff / resume

Updated: 2026-10-22 22:40 CEST
Commit: branch feat84/editor (pushed; not landed)
Implemented: smerge [A] B, ssplit [NAME] (OpsMembership.merge_spaces(), split_space(); without_rooms()/with_rooms()
shared with sremove), sfront [ROOM] DIR and sportal (OpsPortals.set_front(), list/select/style_portal()), Selection.portal;
Portal marks, the front Portal's corner stretch (src/runtime/editor/portal_marks.gd), the Spaces section's Portal list (click
selects, double click goes to the room outside, Make front) and Split off, the room menu's Portals of the ways from the
room; docs/current/editor-and-map-edits.md "Merge, split and Portals".
Validation: quick gate 12 of 12 passed (desktop, 1a1b20399); proof against ebc05d532: space_dump --all, --nodes,
--walker, --discovery 0 differences, room_fingerprint 0 of 3094. space_verbs_smoke: after smerge and after ssplit the
seed room is taken out, moved (mcarry off) and, for ssplit, deleted from the map, every other room staying.
Next action: a look at the marks, the stretch and the Portal list in the editor; then moving another way's Portal by
hand once step 8 draws every way in.
Blockers / unverified: the pointer work is untested in a live editor; another way's Portal cannot be moved or turned.
Proposed TODO / changelog text: FEAT.84: smerge, ssplit, sfront and sportal on the space model; Portal marks, the front
Portal's stretch handles and the Spaces section's Portal list; the shipped map unchanged.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; the editor toolkit landed 10-22/23, only the look is left (critic TS-3 upheld)

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
