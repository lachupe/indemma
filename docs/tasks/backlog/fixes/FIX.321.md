---
id: "FIX.321"
kind: "fix"
status: "done"
priority: "P2"
area: "presentation/exits"
legacy_id: "FIX.321"
owner: "unassigned"
closed: "2026-10-31"
---

# FIX.321 — ONE WAY said where the way back exists but is only unmapped (about 95 false marks)

## Goal and scope

Type: task. Depends on: none.

152 exits lead to a room B that has an exit back in the opposite direction, but nobody mapped where B's exit goes
(no known target, often UNMAPPED). In MUME the way back exists. The client still calls the exit one way:
`MapPresentation.shown_one_way()` asks only whether A is among B's known targets back
(`tools/found_gd/rooms/map_presentation.gd` ~1301-1317). So A gets the "ONE WAY" label, the violet arrow sign and the
minimap stroke, and B gets "NOT MAPPED" (95 outside mazes and random ways; one-ways study
`mume3d-knowledge/proposals/oneways-2026-10-29/README.md` §3.9, rows of kind `reverse-unmapped` in `oneways.tsv`).

Fix: an exit back from B in the opposite direction with no known target makes the exit "not known one way", not
"one way". `says_one_way()`, `exit_warning()` (both the ONE WAY and the NO RETURN branches), `RoomExits.sign_kinds()`
and `Minimap.one_ways()` all go through the one function. Discovery keeps its own reading (`known_targets()`).

## Acceptance

- A rule test on a synthetic map: A east> B, with B west> (no target): no ONE WAY, no one-way sign, no minimap
  stroke at A; B keeps "NOT MAPPED".
- An exit whose B has no exit back at all is unchanged.

## Validation

The presentation smoke that covers exit warnings and the minimap's one-ways; `tools/quick_gate.sh <those>`.

## Decisions and evidence

- Study: `mume3d-knowledge/proposals/oneways-2026-10-29/README.md` §3.9 and §5 step 2. Example: 1707 At the End of the Pier east> 1653 The Pier of the Grey Havens.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: feat/oneway-marks
Implemented: `MapPresentation.back_unmapped()`; `shown_one_way()` is false where the room beyond has a visible exit
back the opposite way with no room at its end. `says_one_way(..., as_known)` is the one function: the floor mark
(exit_warning()), the panel's "oneway", the minimap stroke, and the road sign (`sign_kinds()` asks it with
as_known false); the NO RETURN branch asks it of the neighbour too. `one_way()` itself is unchanged (ranked_targets()).
Result on adra-2026-09-20: 92 exits no longer said one way (tools/exits_today.gd `back_unmapped` and
`was_said_one_way`). Note: the study's example 1707 > 1653 is not one: 1653's west exit is NO_EXIT|SPECIAL, no exit, so
1707 stays one way (silent); picture example 14454 Green Fertile Pasture west> 14455 The Watering Hole.
Validation: tests/exit_marks_smoke.gd (rooms 50/51: no ONE WAY, no sign, no panel flag, says_one_way false both ways;
B keeps NOT MAPPED; 20/21 unchanged).
Next action: none; the mapper's audit is FEAT.162.
Blockers / unverified: whether each is two-way in MUME (FEAT.162).
Proposed TODO / changelog text: No ONE WAY where the way back is only unmapped (92 exits).

Reconciled 2026-10-31 (arch agent): landed on main in da44a881c (one-way marks, with FEAT.158); status set to done. The mapper's audit is FEAT.162.
