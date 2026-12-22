---
id: "FIX.763"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.763 — Map tier: footing reds on the land (placement_contract boulders sunk on slopes, room_mobs, redhorn steps, terrain mask, forest band)
## Goal and scope

Red on main in the map tier (FIX.746). Owner: block B7 (ground, the planes solve).

- placement_contract_smoke: "Every placed thing is within 0.05 of at() or its footing's rule: 367 off", boulders on SLOPE
  footing 0.4-1.4 under at() + lift (8107 Props/boulder*).
- room_mobs_smoke: mobs not on the ground (117641 0.031 for 0.000, 117697, 119730).
- redhorn_pass_smoke: road steps 4.8-4.9 over rough_step_max 4.6 (15266-15269, 15267-15275, 15275-15276); 15269 side 0 a
  cliff down 4.1; 15257 a bush +0.25 over the ground drawn (near FIX.596).
- terrain_smoke R2c: one cell (344, -85) claimed by space:a-musty-old-room masked wrong (20354 of 20355).
- forest_filler_smoke: one open cell (559, -90) one from a lit seed not in the band.

## Acceptance

- each named smoke green, or its line moved to its own ticket. No ratchet ceiling raised; a check that turns out to assert map state is removed or made a warning (AGENTS.md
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
2026-12-02 ~06:30, the Release build session, branch fix/smokes-763:
- placement_contract_smoke: green (1043 checked, 0 off; was 367 off). MapProps.seat_stone() ended with a view-less
  Placement.settle() at the bedded height: a flat ground and lift 0 in the record, so every bedded stone read as sunk.
  Now placed SLOPE on the land's own ground with the sink kept as its lift; heights unchanged. Not yet gated.
  Next: room_mobs, redhorn_pass, terrain, forest_filler smokes (one per job, --random=50 style args from each header).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (4b76a843c0 2026-12-02 One ground under a point: GroundHeight.in_room() reads a cave shell's ); not re-verified by picture.
