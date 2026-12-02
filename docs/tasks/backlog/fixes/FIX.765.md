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
- 2026-12-02, Fable (user away), fornost_ruins_smoke: the line 3902 west / 3933 east is Fornost's city wall (the town's stone ring, whole
  here: no breach, no rubble) with one closed timber gate, the same from both rooms and on along 3934/3935 east, drawn by the bake as a
  ring's gate; no fence course, no watchtowers. By the user's words ("west, the gate is missing"; "and east, the gate is missing. I am also
  quite sure, there should be a city wall, not a fence") over the room words (wooden palisade). Rule: a DOOR way through a town ring is the
  ring's gate, never a ruin_breach; both rooms of a ring side show one wall, across instances too. Options (a) palisade with towers and (b)
  breach only refused. Open for the user: stone (as said) or a tall timber palisade (as the words say). Decision file:
  <storage>/decisions/fable-2026-12-02-fornost-gate.md.
- Fable's tower deletion scoped to Fornost by the coordinator (Bree's 117094 towers are landed work): FenceDoors.build_gate_towers() stays.
- Slice 1 (fix/fornost-gate-765): city_ring.plan() keeps a gate row whole (never ruined); city_ring.lay() drops the side's own enclosure course
  under a stone ring's gate (3902 west's ruin run, rubble, breach). Rule test tests/test_city_ring.py GateInAWholeWall. Smoke: the GateTower
  and kind == fence checks go; a gate leaf hangs in the way.
- Slice 2 (open): palisade_gate() / palisade_side() yield to the ring for a CITY room whose own side sentence names a wall; the ring's kind as
  shared data the bake writes and the GDScript reads (one source, the coordinator 2026-12-02), so 3933-3935 east show the city wall.
