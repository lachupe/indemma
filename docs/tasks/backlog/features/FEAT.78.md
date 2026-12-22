---
id: "FEAT.78"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.78"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.78 — Map editor: rough moves with clashes (red grid, Squeeze button, mclashes), resolved before a pack closes
## Goal and scope

FEAT.76 Q21/Q22 (the user, 2026-10-21). While an Edit pack is open the editor may move or size rooms onto taken cells (today refused, cell_taken). Each Clash (CONTEXT.md) gets a red grid outline on both rooms, a floating Squeeze button that runs mpack on the clashing rooms, a ledger line, and `mclashes` lists them. Relax, the rules and the fitters never make a clash. A pack cannot close with one open; a check refuses clashes on main.

Part of FEAT.76 (map-edit sessions) where it says so; built before the first Edit pack (Q26).

## Acceptance

- The editor's moves are rough (`GeometryOps.rough`, set by `GeometryEditor`): `mset`, the steps, `msize`, a drag, a
  corner handle and `mput` may stand a room on another; a footprint or a side way's model still refuses. The shell's
  scripts stay strict; the macros, the groups, `mrelax` and the layout's rules never make a clash.
- Each clash: a red grid on both rooms, a floating Squeeze button (`msqueeze N`, mpack on its rooms), a line on the
  command line when a step makes it; `mclashes` lists them numbered.
- A pack cannot close with one open: `tools/geo.gd clashes` is refused (exit 1) while one stands; on main
  `hand_edits_hold_smoke` checks the shipped layers have none.
- The shipped map unchanged (space_dump --all/--nodes/--walker/--discovery and room_fingerprint, 0 differences).

## Validation

tools/quick_gate.sh clashes_smoke lift_put_smoke geometry_ops_smoke room_moves_smoke editor_smoke space_verbs_smoke
relax_smoke hand_edits_hold_smoke architecture_smoke; the proof against a dump on the base. The red grid and the
Squeeze button are not looked at in a live editor.

## Decisions and evidence

- A Clash is looked for only from rooms a hand placed or sized (`position`, `local`, a `size` in their frame) or a
  step not laid out yet wrote, so rooms MMapper drew in one cell are none (CONTEXT.md: "automatic layout never makes one").
- Only room on room is rough; a space's footprint and a side way's model still refuse (`footprint_taken`): FEAT.78
  names rooms. `mput front` still looks for a free place.
- Squeeze keeps the rectangle of the room that stood there (no hand line, else the larger, else the lower id); the rest
  share it west to east. It is `mpack`, so it refuses where another room stands in that rectangle.
- "While an Edit pack is open": no pack exists in code yet (FEAT.76's runner). Until it does the editor is always rough
  and the guards are `geo clashes` (the pack's close) and `hand_edits_hold_smoke` (main).
- The ledger line: the command line says each new clash; the pack ledger (LEDGER.md) is FEAT.76's runner's.

## Handoff / resume

Updated: 2026-10-23 (Europe)
Commit: branch feat78/clashes
Implemented: OpsClashes (src/runtime/features/edit/ops_clashes.gd: find, by_design, report, squeeze); GeometryOps.rough with
mclashes, msqueeze and an mhelp "Clashes" line; OpsOccupancy.rect_blocker(rough); rough in mset/steps/msize
(OpsRooms) and mput (OpsLift, its FEAT.78 refusal lifted); ClashMarks (src/runtime/editor/clash_marks.gd: red grid, floating
Squeeze buttons); GeometryEditor rough, its clashes found after each step and layout and new ones said; drag outlines
amber where a drop would clash; tools/geo.gd clashes; hand_edits_hold_smoke's no-clash check on the shipped layers;
tests/clashes_smoke.gd; editor_smoke, room_moves_smoke, geometry_ops_smoke brought to rough moves; lift_put_smoke's
missing tiers.txt line; docs/current/editor-and-map-edits.md "Rough moves and clashes (FEAT.78)".
Validation: tools/remote_gate.sh feat78/clashes (13 named) 13 of 13 passed, python 4 modules; proof on 83c274499
against 00a188ee4 (origin/main): space_dump --all/--nodes/--walker/--discovery 0 differences, room_fingerprint 0 of
3094 (arch:~/mume/storage/feat78/); the merge of main after it adds only tools/remote_gate.sh.
Next action: a look in a live editor (the grid, the Squeeze button's place).
Blockers / unverified: the red grid and the Squeeze button not seen live; "pack open" is not known to the code yet
(FEAT.76's runner): the editor is always rough; the pack ledger's line is the runner's (the command line says it now).
Proposed TODO / changelog text: FEAT.78: the map editor's moves are rough -- mset, the steps, msize, a drag and mput
may stand a room on another, a Clash shown by a red grid and a floating Squeeze button (msqueeze, mpack on its rooms)
and listed by mclashes; tools/geo.gd clashes refuses while one stands and hand_edits_hold_smoke keeps main free of them;
a bridge's deck or a ferry over the room under it is none; the macros, mrelax and the rules never make one; the shipped
map unchanged.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; the editor toolkit landed 10-22/23, only the look is left (critic TS-3 upheld)

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
