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
- 2026-12-18 review HOLD (F1-F4, F6). The game now applies the lab's bay rule (`tools/house_lab/murals.py` `lay`): `PropWallArt.choose_art()` hangs each bay the picture of best fit, then the least used, never one held within `neighbour_reach` (the plan distance between bays), and leaves a bay plain when no free picture is at least `least_picture` both ways; bays are ordered centre first (the bay facing the entrance, else the middle one). A picture the words name hangs once a wall; the other bays of that wall stay plain. A reading with no picture draws from its look through `PropLooks.facet_appearance()` (one path, the area facets apply): the look's `any` fillers, or its `piece` once a wall, as the lab's `picture_set`. 37874 keeps its pilasters (an empty picture draws nothing). The culture `any` lists in rules.json hold only the rooms file's fillers; tharbad and evil have no fillers yet, so they keep their piece.
- 13353: the old check (one mural over 12 m wide) held only for the tiled picture; with one 1:1 picture a wall it cannot hold. murals_smoke now asserts the mural fills its wall's whole floor-to-ceiling band at its own shape. The coordinator's call whether that stands.
- Follow-ups, not in this ticket: a frame for the game's panels; split-floor bays across terraces (lab I10); fillers for the tharbad and evil sets.

## Handoff / resume

Updated: 2026-12-18
Branch: feat/lab-mural-pictures-1217
Implemented: as in the decisions above; `murals_smoke` runs every room of `data/props/murals.json` on the map and asserts no picture twice within reach, nothing over a way or window, the aspect kept and nothing under `least_picture`, on walls and on rock (448 rooms, 499 wall pictures, 117 on rock, 22 items plain); pure `choose_art` cases; the lab's mixed-shapes test asserts it checked something.
Validation: murals_smoke (2794 checks), props_smoke (69119), house_lab_town_smoke (1069), tests/test_lab_town.py (155); quick_gate on the branch.
Next action: re-review; push the store pack `murals` before landing (assets/murals is untracked).
Blockers / unverified: no in-game capture; F5 (small art size) to judge in pictures.
