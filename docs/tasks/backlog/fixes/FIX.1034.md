---
id: "FIX.1034"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.1034 — Map-tier tests lay the map with the bake's pipeline and draw it with the game's readers: elven lids (4 false reds), lava and roads (errors)
## Goal and scope

Three map-tier tests laid the real map (or made-up maps) with the bake's pipeline and then drew it with the game's readers, which read baked records the test never made:

- elven_lids_map_smoke: "every lid over a building in an elven place is elven: 4 are not" (1396, 113269, 114375, 115199). It gave MapRoof the bake's MapBuildings.building() cluster, which has no `roof` record; MapRoof.cluster_is_elven() reads the baked roof.culture_around (src/runtime/rooms/map_roof.gd, written by tools/found_gd/rooms/map_buildings.gd roof_facts()). The four have no culture of their own. A false red, no fault of the lids.
- lava_smoke: "GroundHeight: the layout holds no baked ground records" (an error, exit 0): LayoutPipeline.load() and then a MapWindow.
- roads_smoke: "WayRecords: no way records" three times (an error, exit 0): three made-up maps baked their layout and not their ways.

The class: 29 tests call LayoutPipeline.load(); the ones that then build MapWindow, MapRoomView or MapRoof read half-baked data. tests/test_support.gd open_baked_map() and bake_made_up() are the one way.

Fact and owner: none (tests only).

## Acceptance

- The three tests read what the game reads and log no error.
- Follow-up, not this ticket: a contract test that forbids a test from drawing with the game's builders over a LayoutPipeline result.

## Validation

elven_lids_map_smoke, lava_smoke, roads_smoke by name on the current bake.

## Decisions and evidence

- Found 2026-12-09 in the map-tier run on main (<storage>/tmp/hunt/integ/m3-map) and the after-bake worker's notes (<storage>/tmp/hunt/afterbake.md).
- The same run's reds of miniature_ground_smoke and instance_sea_smoke were this class too, already fixed on hunt/integ (open_baked_map, the made-up map baked), which had not landed; fix/after-bake-faults merges it.

## Handoff / resume

Updated: 2026-12-09 Europe/Riga
Commit: none
Implemented: elven_lids_map_smoke opens the map as the game does and reads the game's BuildingIndex; lava_smoke opens the map as the game does; roads_smoke bakes its made-up maps' ways (fix/after-bake-faults)
Validation: none on a bake
Next action: file the contract test as its own ticket if wanted
Blockers / unverified: see the branch's hand-over for which of the three were re-run green

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: d207bb3bf1 stale tests read what the game reads; ticket's 3 tests unconfirmed
