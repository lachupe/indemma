---
id: "FIX.1088"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
proven: "470966baa114 2026-12-11 variance_smoke"
---

# FIX.1088 — variance_smoke measures an unbaked map: it loads the map and layers by hand, so no baked looks or grounds; opened as the game opens it, 9 checks go red
## Goal and scope

variance_smoke (map tier) passes on main 02b8384cac with two errors (the edit machine's b7 retest: "Passed with errors=: variance_smoke
(2)"; the same alone on the test machine 2026-12-11), verbatim:

- `ERROR: GroundHeight: the baked layout holds no ground records (`grounds`): run the bake` (MapRoomView.begin_build via
  variance_smoke.gd build())
- `ERROR: MapOverlay.resolve: no baked looks (rooms.json.gz `look`): run the bake`

The test builds its rooms from `MapCatalogue.load_map()` plus `OverlayMerge.load_files(MapSource.layers())`, by hand, not the
baked world the game opens (BakedMapLoad.open_map(), test_support's open_baked_map()). So every room it measures has no baked
look and no ground record: its checks guard a map the game never draws. Owned path: tests/variance_smoke.gd.

Fact and owner: none new; the test reads the bake's looks (BakedRooms.looks) and the baked layout's grounds (BakedLayout).

## Acceptance

- variance_smoke opens the baked map as the game does (open_baked_map()) and every check still reads a rule (same room twice,
  banks, hedges, road, rocks, roofs clear of the walls) on what the game draws; no error line; no check dropped without a reason here.

## Validation

variance_smoke by name, alone; tools/quick_gate.sh.

## Decisions and evidence

- Tried on fix/retest-b7-reds (not committed): only the load swapped to `open_baked_map(path)`. 9 checks go red (log
  <storage>/hunt/b7-variance-baked.log): `Room 12641 builds identically twice (0 and 0 meshes)`, the same for 5055, `The road room
  has a floor`, `The lid of 117683 starts clear of the walls: 9.15` (and 117694), `and rises to its own ridge: 13.55/13.60/13.65`,
  `and rises through it: 13.78`. Read: with the baked layout, MapRoomView.build_map_room() alone builds no meshes for those outdoor
  rooms (their floor and sides are drawn by the bake / the ground stage, which the test does not run), and the roof checks compare
  heights in frames that the baked layout moved (rooms at their world height). Each check must be moved to where its rule now
  lives (the drawn ground, the bake's sides, MapRoof in a built window), not loosened.
- Not FIX.746 (cobble albedo, old) or FIX.20 (bands look).

## Handoff / resume

Updated: 2026-12-11 Europe/Riga
Commit: filed on fix/retest-b7-reds (no code change)
Implemented: nothing.
Validation: variance_smoke alone on 02b8384cac: passes with the two errors above (<storage>/jobs/b7r-var.log).
Next action: rewrite the test's load to open_baked_map() and move each of the 9 checks to its rule's owner.
Blockers / unverified: whether the roof checks' 9.15 is a frame mix-up or a real lid height not looked at.
