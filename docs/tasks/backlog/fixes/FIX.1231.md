---
id: "FIX.1231"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Wall murals hang one real picture per wall bay at proper aspect ratio without tiling or covering doors/windows"}
topic_plan: "self"
fast_check: "tests/murals_smoke.gd tests/test_lab_town.py"
deep_check: "tools/quick_gate.sh --landing + post-bake visual check of mural rooms"
implementers: ["01a29441-bbf4-7c72-bbb1-c6cbe8893473", "174c063e-383c-400e-b8fe-65f24f85a6a7", "463dedd3-6e37-4dea-8700-09130f7a0ea1", "Laptop performance and shader tracks"]
landed: "8f304ccc3c69 2026-12-23"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

### 2026-12-19 why the murals do not land yet (laptop session)

Branch feat/lab-mural-pictures-1217 @ e0cb2e471f (main and FEAT.664 merged; the lab town's own files back to main's on
the user's word "Ignore the lab town, just cut it off, and its tests"; murals_smoke no longer calls the removed
RoomSides.raise_walls). Its gate on the test machine (<storage>/tmp/indemma-gate-2340053) still fails: the house lab
builds the colonnade hall and stops with "colonnade-hall: the drawn house does not build (art_picture_unread)" in
test_lab_plots, test_lab_far and test_lab_town_dump (all pass on main 090bf57072). The branch's data
(data/images/library.json, data/props/murals.json, mural_layout.json, rules.json) names mural pictures that are not
in the store on the test machine; the branch does not touch data/store.json. Needed: the session that made the
pictures pushes them to the store (tools/store.sh push, then data/store.json via store.sh record on this branch), or
the data names only pictures already in the store. Also red there: test_fact_owners (run tools/facts.py table --write)
and architecture_smoke (not read yet).

## Audit 2026-12-20

Moved from `gate` to `fixing`: branch `feat/lab-mural-pictures-1217` currently lacks a `Fixes: FIX.1231` trailer and has a red gate (`art_picture_unread`).

## Note 2026-12-21

2026-12-21 (laptop session): the old branch feat/lab-mural-pictures-1217 is superseded by feat/lab-mural-pictures-1219 @ d7c36790ab (House kit, handed over by Grass footing for the 13:00 bake). The murals store pack is pushed (store 57493590, 2026-12-19, 895 files) and holds all ten pictures the 1217 gate missed. The laptop session's pickup of 1217 is released.

## Rescued 2026-12-22 (Orga)

Decision of the user, kept here because the branch that carried it is replaced: "Ignore the lab town, just cut it off, and its tests. Will be fixed later" (2026-12-18, commit 8b6c3e5222 on feat/lab-mural-pictures-1217). The wall art of the game (this ticket) stays; the lab town's part does not land with it. Gap: feat/lab-mural-pictures-1219 @ d7c36790ab, the branch handed over now, does not follow it. It was built without 8b6c3e5222 and still changes the seven lab-town files: tools/house_lab/murals.py, plan.py and town_dump.py, tools/house_lab_view.gd, tools/lib/house_lab_draw.gd, tests/house_lab_town_smoke.gd, tests/test_lab_town.py. For the port: take main's version of these seven files (git checkout origin/main -- FILES) unless the user has said since that the lab town's part may land. A trial merge with main 9bb3d5e71c conflicts in data/store.json and in three of the seven. The other commit missing in -1219, e0cb2e471f (murals_smoke without RoomSides.raise_walls), is in it as 79dcda73c0. Nothing else of -1217 is missing.

## Pictures judged 2026-12-23 (House kit)

13353 hangs one square picture in the middle of a wall about five times as wide, though the words say 'Large murals cover the north and south walls' (<storage>/topics/feat-633/review-43/claude-1221/pictures-bake2/second/hall-long-n.png). One picture a wall is the rule in force, but a whole_wall fresco on a long wall wants a wide picture or two or three different ones side by side; see that before this closes.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
