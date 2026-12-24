---
id: "FIX.1632"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Graphics"
verification: {"visual": "A textured stone wall stands at 11502, 11503 and 11576 where the smooth blocks were"}
topic_plan: "self"
fast_check: "test_side_stones"
deep_check: "trial bake pictures of Tharbad and a field"
implementers: ["8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
stage: "in-progress"
branch: "fix/field-wall-model-1632-1224"
worktree: "mume3d-roadbree"
assignment: {"session": "8a4720e5-4b8c-5511-b19f-daf42d23a017", "name": "Graphics", "machine": "archalpha", "worktree": "mume3d-roadbree", "branch": "fix/field-wall-model-1632-1224", "started": "2026-12-24T09:01:07Z"}
---

# FIX.1632 — The code-made low wall of smooth round stones (drystone_wall) still stands, round Tharbad's houses and elsewhere: replace it everywhere with a modelled, textured wall
## Goal and scope

Request: the user, 2026-12-24, on a Tharbad picture, sent by House kit on the board (266e905e8c8d): "On you last screenshot - I thought we got rid of this procedural wall! Assign this to graphics session" and "i always thought we wanted to replace it with better (even existing) models"
Outcome: no wall is built from separate drawn stones any more, in towns and in fields; the bake lays the installed textured wall model in its place. Line, height, openings, hidden ways and the give-way in side view stay
Depends on: the coming bake (merge/next-bake-1224-housekit); lands with the bake after it
Constraints: ADR 0331 (the bake names the model, the game only draws it), ADR 0454 (muted, worn), docs/contracts/bake-rules.md

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Pictures of 11502, 11503 and 11576 show a textured stone wall, no smooth coloured blocks.
- A rule test: the bake lays no `block` stones for a dry-stone or ruined wall, and what it lays shuts the same line and leaves the same openings.
- Triangles and instances of the walls, before and after, are recorded.

Capture rooms: 11502, 11503, 11576

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Request and first findings, 2026-12-24

The user, 2026-12-24, on a Tharbad picture: "On you last screenshot - I thought we got rid of this procedural wall! Assign this to graphics session". Seen from 11502 (round the two houses across the street), 11503 and the east end of the landing 11576; pictures in storage/topics/drystone-wall-1224 (closeup.png first). What it is, by reading the code, not yet proved on these very pieces: the bake's side course drystone_wall (bake/side_pieces/side_compose.py FAMILY_KIND wall, FIELD_WALL, TOWN_EDGE_KINDS low_wall), single stones drawn in the game from shapes (src/runtime/world/side_draw.gd, piece kind wall) in flat colours with no texture. A modelled, textured wall is already installed and only listed in data/props/imported_pieces.json, no code or data names it: props/meshy-urgent/Dry_Stone_Field_Wall_Run and Dry_Stone_Field_Wall_Broken; docs/current/room-rendering.md says why elven towns have their own low wall model instead. Wanted: this drawn wall appears nowhere any more, in towns and in fields. Keep each wall's line, height, openings, hidden ways and its give-way in side view. First a census of the sides that lay it, then one replacement by rule. Tharbad's house plots should wear the town's own stone: House kit is working there on feat/tharbad-finish-1224 (city wall, gate tower, street walls) and leaves this wall to Graphics. Whether a bake is needed depends on the way chosen: a drawing-only swap of the course for the model would need none.

## The user's direction, 2026-12-24

"Not sure, i always thought we wanted to replace it with better (even existing) models". So: a better model, an installed one is fine. No earlier decision to replace this wall was found in the tickets searched (find and list by words, not every record).

## The user's decision 2026-12-24, Tharbad

On 'the model is a rough field wall. That suits farmland, but Tharbad is a city of cut stone ... A cut-stone version for towns would need a new model' the user, 2026-12-24: 'Let House kit session choose what to draw there then'. So House kit names the wall for Tharbad; Graphics lays the field wall elsewhere and gives the bake one place where a town's wall model is named.

## Performance and looks, the user 2026-12-24

The user, 2026-12-24: 'When replacing such models, keep performance in mind. We need LODs, we need looks'. Every replacement records triangles near and far, instances and draw calls before and after, and has working distance levels.

## House kit's choice for Tharbad, 2026-12-24

House kit's choice for Tharbad, 25 sides (counted in side_pieces.bin, mesh block, frame space:tharbad). (1) NO low wall on the 19 sides round the five blocks between the streets, a street house closes each block and the wall only hides its foot. Block A alley_house: 11504 north, 11502 west, 11515 south, 11516 east. Block B market_house: 11506 north, 11508 east, 11513 south, 11516 west. Block C painted_house: 11514 north, 11522 east, 11524 south. Block D alley_house: 11499 west, 11515 north, 11525 south. Block E: 11511 east, 11518 east, 11512 west, 11517 west, 11520 south: has no house yet, House kit puts one there on feat/tharbad-finish-1224; both must be in the same bake. Best as a rule, not a list: a side whose block a street house (street_plots.json, ring_houses.json, street_widths.json fronts) closes on all faces lays no low wall. The side stays closed; its owner is the house. (2) Cut-stone low wall on the other 6: 11564 south, 11574 north and east, 11602 east and west, 119659 west. Model by House kit, in the city wall's stone: 4.0 m long, 1.2 m high with its coping, 0.5 m deep (coping 0.6), origin at the middle of the foot, length along x, both faces finished, flat ends that join without a slot; planned path assets/house_parts/tharbad/low-wall.glb. I send you the SHA when it is there. Until then your place-names-its-model data row can be prepared with these sizes.

## House kit's choice for Tharbad 2026-12-24

Board ea85004c9047. (1) No low wall on 19 sides whose block a street house closes on all faces, by rule from street_plots.json, ring_houses.json and street_widths.json fronts, not a list; the side stays closed. A: 11504 north, 11502 west, 11515 south, 11516 east. B: 11506 north, 11508 east, 11513 south, 11516 west. C: 11514 north, 11522 east, 11524 south. D: 11499 west, 11515 north, 11525 south. E: 11511 east, 11518 east, 11512 west, 11517 west, 11520 south: House kit's house for it comes on feat/tharbad-finish-1224, both in the same bake. (2) Cut-stone low wall on 11564 south, 11574 north and east, 11602 east and west, 119659 west: House kit's model, planned assets/house_parts/tharbad/low-wall.glb, 4.0 long, 1.2 high, 0.5 deep (coping 0.6), origin mid foot, length along x.

## Note 2026-12-24

2026-12-24, lead's check of 54030d2765: bake lays the model, ground followed along its length, distance levels proved (3059 to 475 triangles). Open before review: (1) runs under about 3 m become rubble heaps; in the stored layout 1,406 of 3,136 runs are under 3.15 m (493 under 0.6 m, 329 from 0.6 to 1.5, 449 from 1.5 to 3.15), so a short wall piece is needed; cutting one from the same model needs the user's exception to 'never cut', a new one needs the user's word on credits. (2) Tharbad's 19 sides: house data asked from House kit. Near triangles about 2.1 times the old stones, instances about 20 times fewer.

## Note 2026-12-24

Correction to the lead's check of 2026-12-24: 1,271 (not 1,406) of 3,136 runs are under 3.15 m, 41 percent.

## Note 2026-12-24

The user, 2026-12-24, on cutting a short piece from the wall model against the rule 'never cut': 'Trz to, blender or whatever is ok'. Exception for this wall only.

## Note 2026-12-24

The user, 2026-12-24, on the short pieces' picture (storage/topics/drystone-wall-1224/short/look.png): 'Looks very good to me, we should use your blender skills more'.

## Note 2026-12-24

2026-12-24: built in full, fix/field-wall-model-1632-1224 @ fae4e810cb, in review. From the stored layout: 3,680 pieces for 102,218 stones; near triangles about 8.0M against 4.9M over the world. Needs the props pack with the two short pieces, and a bake.
