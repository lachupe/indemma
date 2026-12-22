---
id: "FIX.849"
kind: "fix"
status: "superseded"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.849 — The game reads the in-place building model from the bake's record (FIX.797 follow-up)
## Goal and scope

A building drawn where it stands takes its model from DoorLook.building_model(), which the bake's Godot step (bake/steps/bake_facts.gd) runs and ships as the settle file's `house_floors` for the pads, while the game calls the same owner live (MapRoof.named_house_model()). Fable's review (2026-12-03): the fact belongs to stage 4 and the game should read the record. Ship the in-place models in the world pack and make MapRoof read them; an older world without the record is refused with a message (where-things-are-decided rule 3).

Fact and owner: building.in_place_model (owner src/shared/rooms/door_look.gd:building_model, stage 4 since FIX.797 H1)

## Acceptance

- The world pack carries every in-place room's model; MapRoof and EdgeTable read it and call no chooser.
- An older world without it is refused with a message, never drawn from a live pick.

## Validation

quick_gate; entrance_models_smoke's drawn checks (FIX.797 H1) and smial_roofs_smoke; a bake.

## Decisions and evidence

Filed by the Coordinator's answer to H1 ask 5 (2026-12-03): a declared mirror with fixture parity for the pick now (tests/fixtures/pool_pick.json), the game reading the record as this follow-up, P2.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none (filed from fix/chooser-types, FIX.797 H1)
Implemented: nothing yet
Validation: none yet
Next action: price the world-format change (one record, one reader) and pick a package
Blockers / unverified: none

## Superseded 2026-12-17 (old bugs batch 17)

Done by later work, not by a branch of its own. The fact moved past what this record asked: building.in_place_model is a stage 3
(bake Python) fact since FIX.797 step 3b and hunt/ways 2026-12-09, owner bake/room_rules/side_records/door_models.py:building_model,
recorded on the house record (edges.json.gz houses `model`, fact house.front) and in the baked layout's buildings clusters
(bake/layout_py/map_buildings.py roof_facts() `house`).
- The game reads the record: MapRoof takes `named_model` from the cluster's `roof.house.model` (BuildingIndex over the baked layout's
  `buildings`); MapRoof.named_house_model() and ways_out() were deleted in FIX.934 slice 2 (106ec02fdf). `git grep
  "building_model\|in_place_model" -- src` is empty; the facts row forbids `DoorLook\.building_model\(\w` everywhere. The GDScript chooser
  is left only in the found layer's tools/found_gd/edges/door_look.gd (the edges mirror, parity tools/edges_parity.py).
- No live pick is left to fall back on, so an older world can never be drawn from one; the rows world is read only at its own format
  version (src/shared/map/world_rows.gd) and a layout made for another map is refused with a message (baked_layout.gd fill()).
- Guards: tests/test_house_model_owner.py, tests/entrance_models_smoke.gd (the row's drawn_check), tests/test_edges_houses.py.
