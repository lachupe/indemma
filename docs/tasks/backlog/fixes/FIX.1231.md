---
id: "FIX.1231"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1231 — Wall art repeats one picture along a whole wall, and small art is one metre
## Goal and scope

Request: the user, 2026-12-17 (house kit session): "Murals? Actually better murals, with proper placement? Right now we often place like 20 dame mural images next to each other. Or just one small one." Then: "We need murals in many different settings - houses, dwsrnen halls, caves."
Outcome: a wall picture is drawn once, at a size taken from its wall and the picture's own proportions; a long wall gets several bays with different pictures or one large centrepiece, never one picture repeated side by side. Small art is sized to its wall, not a fixed metre.
Cause found (2026-12-17): `PropWallArt.art_places()` gives `whole_wall`, `band` and `between_columns` art every run of the wall, and the drawing sets `uv1_scale.x = round(across)`, so one picture tiles as many times along as the wall is long over its height (`src/runtime/rooms/prop_wall_art.gd`, the material near "as many along as fit"); `CaveWallArt.onto_rock()` projects the same count of pieces onto rock. `small` is `1.0 / drawn`, one metre whatever the wall. 87 rooms in `data/props/murals.json` ask for `whole_wall`, 25 for `band`, 6 for `between_columns`, 116 for `small`.
Depends on: the bay and mural rule proved in the house lab (FEAT.633 slice 15, branch feat/lab-murals-1217); this ticket applies the same rule to the game's wall art for rooms outside the kit (caves, ruins, halls drawn today).
Constraints: ADR 0212 one owner per fact (the mural size and spacing numbers live in one data file read by both); FEAT.17 keeps owning which art a room's words ask for.

Fact and owner: wall art placement, `PropWallArt.art_places()`; the numbers move to the owner the lab slice names.

## Acceptance

- No wall shows the same picture twice side by side; a whole-wall or band request on a long wall is split into bays, each with one picture at its own proportions, or one large picture centred.
- Small art scales with the wall it stands on and stays readable from the default camera.
- Rock walls (caves) follow the same rule.

## Validation

A runtime rule test over the wall-art places: no repeated texture along one run, each picture's drawn aspect equals its texture's, nothing over a way. Pictures of a whole-wall room, a band room and a cave room before and after.

## Decisions and evidence

- 2026-12-17: filed by the house kit session from the code reading above.

## Handoff / resume

Updated: 2026-12-18
Commit: b42b595e89 (branch feat/lab-mural-pictures-1217)
Implemented: prop_wall_art.gd art_places reads data/props/mural_layout.json (margin, least picture, widest bay, band shares) and splits every long enough run into equal bays; lay_art lays one picture a place at its texture's aspect with uv1 scale one, no repeat; a reading's picture and `also` pieces are taken in turn; framed paintings with a picture hang that picture; cave decals project one picture at its aspect. Panel top 3.05.
Validation: murals_smoke (map, 834 checks; check_one_picture asserts no tiled UV and the aspect kept), props_smoke (map, 69210 checks), house_lab_town_smoke (1069 checks), tests/test_lab_town.py; quick_gate on the branch.
Next action: review; store push of the new pictures before landing.
Blockers / unverified: no in-game capture (a package was running); upper-band pictures are small (0.67 to 0.85 of the wall); the game panel has no frame; brightness is a look decision.
