---
id: "FIX.765"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.765 — Map tier: sides and walls reds (town_sides lids and open sides, side_one_drawer 117986, ground_edges a-lonely-hill, ceilings hall crown, fornost gate, great gates terrace)
## Goal and scope

Red on main in the map tier (FIX.746). Owner: block B5 (closed sides in towns and spaces; B4 for the open land).

- town_sides_smoke: "Every town lid sits on its walls and over its rooms (2 do not)": 117693 Heavy Wool Marquee sunk 0.09,
  117690 A Small House floats 1.71; "No town leaves a side with no way out open (14)".
- side_one_drawer_smoke: "117986:north (Southern Base of Bree-hill, land) no_record shown by none" (B4).
- ground_edges_smoke: "A room and a footprint stand apart only across a side a fact faces": 7268 north, 7267 south, 7270 west
  by space:a-lonely-hill, 2.7-3.3 apart.
- ceilings_smoke: round 37246 a hall of 13 rooms every one crowned (crowned < hall_rooms wanted; near FIX.426).
- fornost_ruins_smoke: "3933: the gate stands between two towers" fails.
- great_gates_smoke: "the terrace stands a storey over the Threshold: 5.79"; "the Threshold at the road's level: 60.87, 61.47".
- wall_foot_courses_smoke ("2427 north Course0 kit= piece=gate"): fixed on fix/stabilize-1201 (a way's own piece is not
  stood on courses of itself).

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
