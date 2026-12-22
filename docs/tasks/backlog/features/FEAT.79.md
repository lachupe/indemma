---
id: "FEAT.79"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
legacy_id: "FEAT.79"
owner: "unassigned"
closed: "2026-11-03"
---

# FEAT.79 — Map editor: lost hand places shown (in-game marker, panel counter running mstale, ledger line); pack close blocks
## Goal and scope

FEAT.76 Q17/Q23. A room's hand position is lost when it is no longer applied: its space was rejected, no layer names its space, the room moved to another frame, or the map no longer puts it at `was` (editor-and-map-edits.md, "Hand positions the map moved"). Show it: an amber outline with a "lost" pin in game, a counter on the editor panel that runs `mstale`, a ledger line under the edit that caused it. Pack close stops while any is open; a contract test keeps a hand entry from being dropped silently on main.

Part of FEAT.76 (map-edit sessions) where it says so; built before the first Edit pack (Q26).

## Acceptance

- A lost hand place (`OpsWhere.lost()`: a position the layout does not apply -- its space turned down or undefined,
  its frame gone -- or applies over a base the map moved) is shown while the editor edits rooms or spaces: an amber
  outline on the room's floor and a "lost" pin over it (`LostMarks`; a click selects the room and runs `mwhere`).
- The panel header counts them over the whole map ("Lost hand places: N"); a click runs bare `mstale`, which lists them
  numbered with why and the step after which each was lost.
- After each layout the command line says each newly lost one under the step that lost it ("Lost: ROOM: why, lost
  after: STEP"), kept in `GeometryOps.lost_after` for the session.
- `tools/geo.gd lost` is refused (exit 1) while a lost place is not on `data/lost_places_known.json`;
  `tests/hand_edits_hold_smoke.gd` fails on main the same way.
- Nothing drawn changes (space_dump --all/--nodes/--walker/--discovery and room_fingerprint, 0 differences).

## Validation

tools/quick_gate.sh lost_places_smoke hand_edits_hold_smoke clashes_smoke space_verbs_smoke geometry_ops_smoke
room_moves_smoke editor_smoke architecture_smoke (desktop); the proof against a dump on the base; then
`tools/remote_gate.sh feat79/lost-places --auto`. The marks and the counter are not looked at in a live editor.

## Decisions and evidence

- The shipped layers held 368 lost places when this was built (`geo lost` on e903d4322): 352 positions whose base the
  map moved (most in Moria, applied over the moved base) and 16 `room_not_in_frame` whose frame is gone. A close that
  blocked on any would never close, so `geo lost` and the contract test block on lost places not on the known list
  (`data/lost_places_known.json`, by room key); the list only shrinks, the test says how many on it are answered.
- A position kept for a frame that still stands (a room put into a space keeps its world position for when it is taken
  out: off_lines()'s `kept`) is not lost: it is left alone on purpose.
- "Ledger line": the FEAT.76 pack ledger does not exist yet; the editor says the line on the command line under the
  step and mstale's list carries the step. The pack runner writes it into LEDGER.md when it is built.
- Bare `mstale` lists (it was refused); `mstale move|keep|drop [ID...]` answers as before.

## Handoff / resume

Updated: 2026-10-23
Commit: branch feat79/lost-places
Implemented: OpsWhere.lost(), lost_line(), lost_report(), known_lost(); bare mstale; GeometryOps.lost_after;
GeometryEditor.lost, refresh_lost(), show_lost(), the panel's counter, "Lost:" lines; LostMarks (src/runtime/editor/lost_marks.gd);
tools/geo.gd lost; data/lost_places_known.json; tests/lost_places_smoke.gd, hand_edits_hold_smoke's none_lost(),
room_moves_smoke's editor checks; docs/current/editor-and-map-edits.md.
Validation: see the hand-over to the coordinator.
Next action: none (FEAT.76's runner writes the ledger line).
Blockers / unverified: the marks, pins and counter not looked at in a live editor.
Proposed TODO / changelog text: FEAT.79: lost hand places shown in the editor (amber outline and "lost" pin, a panel
counter that runs mstale, a "Lost:" line under the step that lost one); tools/geo.gd lost blocks a pack close on any not
among the 368 known; the shipped map unchanged.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): needs-verification; the editor toolkit landed 10-22/23, only the look is left (critic TS-3 upheld)

## Review 2026-11-03

Verified by machine (tools/verify_tickets.py check: the record's named checks pass on main): approve. Its named smokes and tests pass on main 9a7bceb3a (arch, 2026-11-03); closed on the user's standing word to close what tests good.
