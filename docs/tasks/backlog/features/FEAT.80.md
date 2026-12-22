---
id: "FEAT.80"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.80"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.80 — Map editor: mlift/mput move a selection across frames keeping its arrangement
## Goal and scope

FEAT.76 Q24. `mlift` takes the selection with its arrangement (relative positions, sizes, rooms over and under); `mput` drops it at the pointer or a cell in the frame looked at (world, a space, a miniature), rewriting every position in the new frame so nothing is lost. Clashes allowed on the drop (FEAT.78). `mput` beside a space's front Portal adds rooms in front of it (FEAT.83 design, 2026-10-22).

Part of FEAT.76 (map-edit sessions) where it says so; built before the first Edit pack (Q26).

## Acceptance

- `mlift` takes the selection (and the rooms over and under it where mcarry says) up with its arrangement, writing
  nothing; `mput [X Y [Z]] [in SPACE|world]` puts it down in that frame or the frame looked at, the first room at the
  cell given, the rest beside it as they stood, every position rewritten there: a `local` in a space (the rooms join it),
  a `position` in the world; the spaces left keep their other rooms where they stood, the last rooms of one dissolve it.
- `mput front [SPACE]` puts it down in front of the space's front Portal, in the frame that Portal stands in.
- Neither changes the shipped map (space_dump --all/--nodes/--walker/--discovery and room_fingerprint, 0 differences).

## Validation

tools/quick_gate.sh lift_put_smoke geometry_ops_smoke space_verbs_smoke room_moves_smoke editor_smoke architecture_smoke
space_portals_smoke layout_pipeline_smoke mapedit_request_smoke; the proof against a dump on the base. The panel buttons
are not looked at in a live editor.

## Decisions and evidence

- Every frame counts MMapper's cells (a space's storey 0 at its rooms' own cells), so the arrangement carries over by a
  plain shift: no scale or turn between frames, a miniature's rooms written in its own frame as ever.
- `mput` with no cell puts the rooms down at the numbers they were lifted at, in the frame looked at or named: lifting
  out of a space and `mput in world` leaves them standing where they stood.
- Membership: the rooms leave every space naming them that the target does not stand in (a town round a house keeps
  them when they go into the house) and join the target; the room a space is entered from cannot go into it (sfront
  another way first). Their old `local`, and a `position` framed in the frame left, go; a world `position` stays while a
  room is in a space.
- "Beside the front Portal" is read as: in the frame the Portal stands in, on the side its way comes from (toward the
  room outside, else against the way's direction), centred on it, the first free place within 8 cells, shifted by whole
  cells, the first room on the storey of the room outside. Confirmed by the user, 2026-10-23: "Keep it as built: mput
  front puts the rooms outside the space, on the side its front way comes from." (not added to the space, as sinto).
- A clash on the drop is refused (cell_taken, footprint_taken) until FEAT.78 lets a drop make one. So is a put out of
  a space onto the cells its own footprint covers in the frame round it (lifting a tunnel's rooms and `mput in world`
  where they stood): put them beside it.
- mhelp lists mlift and mput on a line of their own, "Frames" (the Rooms line was at its 260-character limit).
- The drop at the pointer (2026-10-23, branch editor/toolkit): Rooms' "Put down at the pointer" arms the next click on
  the floor, which runs `mput X Y Z in FRAME` there (PointerDrop, src/runtime/editor/pointer_drop.gd): the first lifted room's
  middle under the pointer, a quarter cell (Ctrl whole), the frame and storey of the room under the pointer; the
  outlines follow the pointer, amber where the drop makes a Clash (FEAT.78), red where refused. Tested in
  room_moves_smoke (armed, target, outline drawn, click echoed); not looked at live.

## Handoff / resume

Updated: 2026-10-23
Commit: branch feat80/mlift-mput
Implemented: OpsLift (src/runtime/features/edit/ops_lift.gd): mlift, mput, mput front; GeometryOps.lifted, VERBS, HELP, SETTLES,
READS_LAYOUT; the panel's Lift, Put down in this frame and Put lifted in front; tests/lift_put_smoke.gd and
geometry_ops_smoke's check_lift(); docs/current/editor-and-map-edits.md "Lift and put".
Validation: quick gate 11 of 11 passed (desktop, own test worktree ~/mume/mume3d-feat80-tests, 50afcb959: the 9 named
plus the always pair); proof against 55df9cf93 (origin/main): space_dump --all, --nodes, --walker, --discovery 0
differences, room_fingerprint 0 of 3094 (arch:~/mume/storage/feat80/).
Next action: none (the pointer drop is on editor/toolkit).
Blockers / unverified: the panel buttons and the pointer drop not looked at live.
Proposed TODO / changelog text: FEAT.80: mlift and mput move a selection into another frame (the world, a space, a
miniature) keeping its arrangement, every position rewritten there; mput front puts it in front of a space's front
Portal; the shipped map unchanged.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; the editor toolkit landed 10-22/23, only the look is left (critic TS-3 upheld)

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
