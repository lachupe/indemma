---
id: "FIX.230"
kind: "fix"
status: "done"
priority: "P1"
area: "tests/geometry"
legacy_id: "FIX.230"
owner: "unassigned"
closed: "2026-10-16"
---

# FIX.230 — sloping_runs_smoke red at Durin's Chimney: the shaft's void sides

## Goal and scope

The map-tier `tests/sloping_runs_smoke.gd` was red on main (seen by FEAT.29's gate on 2026-10-16, the same on a
clean origin/main 6e8454a28): round the three Azaghal's Way centres, 12 of 624 room edges failed "the rock at a
room's edge stands at that edge's floor", all at Durin's Chimney 37216 side 3 and 37218 sides 2 and 3 ("the rock's
ground 64.40, the floor 66.70"). Owned path: `tests/sloping_runs_smoke.gd` only.

## Decisions and evidence

- Cause: MAPEDIT.22 (with MAPEDIT.17, batch chimney-stair, landed 2026-10-15). `ChimneyLevels.holes_for()` cuts the
  shaft's pocket out of the surround as holes marked `void`, each with the storey's own level as its `floor` (64.40).
  The Azaghal's Way rooms 37216 and 37218 stand raised off their storey (66.70) with their open sides over the pocket.
- A diagnostic run (2026-10-16) put every one of the 12 failing samples inside `Field.in_void()`, and every edge of
  those rooms off the void at the floor (37215, 37216 side 1). Over a void the surround draws no triangle
  (`InstanceSurround`, the `in_void` skip in the mesh builder); the shaft's own face hangs from under the floor
  (`ChimneyShaft`). So the 64.40 is a value nothing draws: the drawing is right, the smoke's contract did not know the
  shaft yet (as ground_edges_smoke had not known FIX.159's rope bridge).
- Not changed: the hole's `floor` (it still steers the blend of the rock next to the pocket), and so not the Chimney's
  look the user accepted.

## Acceptance

- The smoke skips a room side over an open shaft's void and counts it apart (`void_edges` in the surround's line);
  every other edge keeps the 0.45 tolerance.
- Result: green, 56 checks; `over_edges` 0 everywhere; `void_edges` 12 round each Azaghal's Way centre (exactly the
  12 that failed; edges 624 -> 612), 27 round the Great Stairway 34356, 9 round Hwain's Way 37880 (those passed
  before too: their rooms are not raised off the storey).

## Validation

`tests/run_all.sh --map=/home/db/mume/adra.xml sloping_runs_smoke chimney_shaft_smoke`, then
`tools/quick_gate.sh sloping_runs_smoke chimney_shaft_smoke` (logs in the handoff note).

## Handoff / resume

Updated: 2026-10-16
Branch: claude/fix-chimney-sloping-runs (worktree /home/db/mume/mume3d-chimney-sloping), cut from origin/main 4b1289426.
Next action: the coordinator lands it; none else.
Blockers / unverified: none (a test-contract change; nothing drawn changed).
Proposed changelog text: FIX.230: sloping_runs_smoke green again. It flagged Durin's Chimney's rooms 37216 and 37218,
whose open sides hang over the shaft MAPEDIT.22 draws: the rock there is cut away and its ground value is never drawn.
The smoke now counts a side over the shaft's void apart instead of failing it; nothing in the game changed.
