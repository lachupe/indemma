---
id: "FEAT.81"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.81"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.81 — Map editor: mstorey N and mheight above/level/at: two height commands, marked needs bake
## Goal and scope

FEAT.76 Q25. `mstorey N`: the room belongs to this storey (MMapper's storey wrong); the bake sorts the land. `mheight above B [by U] | level B | at U`: the room is higher ground; writes a statement into data/overlays/heights_hand.json, storey kept, the bake raises the land. Both marked "needs bake"; usable in the world frame, where the Elevation field is read-only today. Opus asks which is meant when the words do not say.

Part of FEAT.76 (map-edit sessions) where it says so; built before the first Edit pack (Q26).

## Acceptance

- `mheight above B [by U] | level B | at U` writes one hand height statement per room into
  data/overlays/heights_hand.json (the next HS id, reason after `--`, author, made, evidence), replacing the room's
  earlier one of that kind; `mheight off` takes them out; bare `mheight` lists them with the bake's verdict or "needs
  bake". The room's storey is kept.
- `mstorey N` puts the room on storey N now (its position, as msetz) and writes a `storey` statement for the bake.
- Both only for rooms of the world's frame; each one step, undone with the rest; a plan never writes the file.
- "Needs bake" (a statement heights.json has not seen) is counted in the Rooms section.
- Nothing drawn changes until an edit.

## Validation

tests/height_commands_smoke.gd (a scratch copy of the file), geometry_ops_smoke's check_heights(), room_moves_smoke's
mhelp; the branch's one quick gate. Not tried in a live editor; the bake's reading of kind `storey` not built.

## Decisions and evidence

- The statements go straight into heights_hand.json (as the record says), not the overlay: the bake already reads it;
  undo covers it through the step's diff ("heights": the file's statements before and after).
- `mstorey` writes the overlay position too, so the room is drawn on that storey at once (HeightStory.apply_storeys()
  moves only rooms on the storey the bake saw). The bake drops a hand storey with no reason (storeys_dropped), so the
  statement is that reason; reading kind `storey` is the bake owner's (bake/ is not this branch's). Until then
  the bake lists it held false (malformed) and does not fail.
- `mheight at U` is in the world's units, as the file's `at` (HS.20 124.5), not mraise's room units.
- "Opus asks which is meant when the words do not say" is the pack session's job (FEAT.76), not the command's.

## Handoff / resume

Updated: 2026-10-23
Commit: branch editor/toolkit
Implemented: OpsHeights (src/runtime/features/edit/ops_heights.gd); GeometryOps mstorey/mheight, heights_path/heights,
diff "heights" in write()/diff_empty()/merge_diff()/copy_on(); GeometryEditor commit's do/undo of the file, the Rooms
section's "Needs bake" line; the Elevation field's why; tests/height_commands_smoke.gd; docs "Heights of the world".
Validation: see the branch hand-over.
Next action: the bake's owner reads kind `storey` in bake/story.py.
Blockers / unverified: not tried live; a bake has not run on an editor-made statement.
Proposed TODO / changelog text: FEAT.81: mstorey N and mheight above/level/at write the hand's height statements for
the world's rooms (heights_hand.json), undoable, listed "needs bake" until a bake has seen them.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; the editor toolkit landed 10-22/23, only the look is left (critic TS-3 upheld)

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
