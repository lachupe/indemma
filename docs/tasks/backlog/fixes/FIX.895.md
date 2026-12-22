---
id: "FIX.895"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
proven: "470966baa114 2026-12-11 terrain_smoke"
closed: "2026-12-12"
---

# FIX.895 — terrain_smoke R2c red on main: one cell of the surface mask is not its room's (after bake1204; FIX.807's decks a suspect)
## Goal and scope

tests/terrain_smoke.gd's R2c is red on main 570a0b780 (bake1204's world; UI Fixes' run, 2026-12-04, one run through godot_slot):
"R2c: the mask at 2 texels a cell is the rooms' cells, as before: 0 uneven, 1 wrong, 20354 of 20355 cells (627 on the land; 275 cells
held in part, 24 texels apart there)". One cell of the surface mask is not its room's.

Suspect (the coordinator, 2026-12-04): bake1204 landed FIX.807 (room.deck read from the client, MapPresentation.deck_over_water(), in place
of the name regex DOCK_WORDS): it changed which rooms the water stage treats as docks and lays water under (water_bake's docks, dock_water,
frame_land's decks). A dock's rect lays its reach's water to its edge (dock_water.rects()); a room that became or stopped being a deck may
leave one cell of the mask the water's or the land's against its room. The water and sea masks are the bake's (water_bake, frame_land).

## Acceptance

- terrain_smoke's R2c green on the next bake: every cell of the mask at 2 texels a cell is its room's.

## Handoff / resume

Updated: 2026-12-04 (UI Fixes)
Commit: none (record only)

Next action: name the wrong cell (the smoke's R2c detail, or a probe of surface_mask.bin against the rooms' cells), then check whether it is a
dock's cell that FIX.807 moved; if so, it is UI Fixes' (round 3).
