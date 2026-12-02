---
id: "FIX.765"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5236f7b8c618 2026-12-02"
stage: "user"
stage_note: "forced to the user without verifier pictures by the user, 2026-12-02: \"Please, force this.\" (the tickets waiting for a screenshot)"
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

2026-12-02 (Cities session, fix/town-reds-765), measured on main 925d2c9e6 (all six still red), per red:
- town_sides lids (117693 sunk 0.09, 117690 floats 1.71): MapRoof.fit() only ever raised a lid from the kits' tallest eaves (6.5), capped at
  MAX_BASE 6.5, and read a side's top with the land's rise under it. 117690's north wall stands 2.6 up its slope (7.35 over the floor with
  the rise, 4.75 its own) and capped the lid at 6.5 over walls of 4.4-4.79; 117693's Mannish kit walls (the bake's) stand 6.59, over the cap.
  Fixed: once every room under it is measured, the lid settles on its rooms' walls down as well as up; a wall the bake lays counts at its own
  height (uncapped), the room's own built pieces up to MAX_BASE; no land rise (a wall on a bank rises through the eaves as a gable end).
  town_sides: 351 lids, 0 off; smial_roofs_smoke green.
- town_sides "No town leaves a side with no way out open (14)": all at Gabil Felak 62/63/64/73 (a cavern hall drawn as a CITY town): Blue
  Mountains' area (FEAT.285), routed there by the Coordinator.
- ceilings_smoke: the 718 script errors were the test's own (probe of a ceiling with no mesh), present on 8aab442da too; the probe reads such a
  ceiling as none. The smoke runs over 900 s while a bake runs: judged in the package gate.
- great_gates_smoke: the two checks pinned today's floors (4.6 +-0.3, 0.5): now the rules the user's words give ("about a storey" over the
  Threshold: 0.75-1.5 storeys; the Threshold a walkable step from the road). The stair check (its top meets the terrace) was green. Green.
- fornost_ruins 3933: since MAPEDIT.1107 the ruins are an instance; the way 3933 east / 3902 west crosses frames. The check now looks at both
  rooms: neither draws the gate towers. The bake draws Fornost's ruined stone ring with a breach at 3902 west and a fence course at 3933 east;
  no palisade gate. A design question (which stands there), put to Fable through the Coordinator. Still red.
- ground_edges a-lonely-hill (7268 N, 7267 S, 7270 W): a rule space's footprint against the open land's rooms: block B4, not towns.
- side_one_drawer 117986:north: Release's (fix/gem-sides-held-775).
- 2026-12-02 gate (fix/town-reds-765): with the crash gone, ceilings_smoke runs to its checks and shows reds the crash hid (red on main too,
  unseen): DoorLeaf off the floor 0.07-0.35 at 34286, 34302, 750, 112155 ("every wall piece stands on the floor"); hall crowns at 37246
  (13 rooms crowned, the crown wanted over the middle alone) and 9242 (no hall rooms found); 112064's dark ceiling not built; Round 1 room 67
  shows no ceiling looking up. Not towns: for the Coordinator to route. The one crash left (a room with no ceiling node) now reads as a red.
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
- 2026-12-02 (package house785 failed at the release's side-frames verify: 20 T8 "enclosure does not run 3 units"): slice 1's yield also took
  the side's run where the ring left a hole: a palisade ring's gate (the Dunlending camps, a-burnt-down-house) and a stone ring's way into a
  place entered apart (`into`: the ring ran whole and clear() took two whole modules out of the way's corridor, 102572 N a hole 7.7 wide
  beside a way 2.9 wide; Fornost's 3851 W, 108503 E; Tharbad 11507 S at GATE 7.0). Fixed at the source: the yield is a stone ring's only;
  a stone ring's gate (into a place apart too) is cut as wide as the clear way plus a module's overlap and GATE_EDGE each side (no gatehouse,
  no gate model), so its flank modules stand clear of the corridor (T3) and run to its frame (T8); T8 reads the ring's flank pieces of the
  side (its `apart` key) as the way's run. Reproduced and checked with the side stage on house785's own world
  (<storage>/release-keep/20261202-043619.1FNO/land): before 20 failures in frames, after 0 (T0-T9 0, exit 0); 3902 west: no ruin course
  and no breach, the ring's 4 modules either side of the gate.
