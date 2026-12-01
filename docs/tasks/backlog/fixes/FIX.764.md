---
id: "FIX.764"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.764 — Map tier: ways up and down reds (ways_toward 60837, door_ways_down 12926 trapdoor, height_invariants plate 101676, ceilings door leaves over the floor)
## Goal and scope

Red on main in the map tier (FIX.746). Owner: block B10 (ways up and down).

- ways_toward_smoke: "The stairwells to a room beside run toward it: away [60837 down]".
- door_ways_down_smoke: "12926's trapdoor opens" fails.
- height_invariants_smoke: "every plate's floor reads exactly at its centre: 1 off of 18589 [[0.906, 101676]]".
- ceilings_smoke: door leaves standing over the floor ("34286 DoorLeaf at 0.26", 34302 0.25, 750 0.35; DoorLeaf/DoorHeap,
  the cave shell's rubble door, 8c99438ce "seated on the real floor"; block B1 if the shell's floor is the cause).
- stairs_smoke is FIX.725 (ways in tunnels reach about 5, not a storey).

## Acceptance

- each named smoke green. No ratchet ceiling raised; a check that turns out to assert map state is removed or made a warning (AGENTS.md
  principle 2), not re-recorded.

## Validation

`tests/run_all.sh --no-cache NAME_smoke ...` for the smokes named above.

## Decisions and evidence

Logs: `stab/map-main/` and `stab/map-main2/` in the scratch folder (SCRATCH, machine.conf) (NAME.log), main 8aab442da, 2026-12-01, found by FIX.746.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing
Validation: the reds above on main 8aab442da
Next action: read the first named smoke's log and find the cause
Blockers / unverified: whether a red needs a bake to show its fix
