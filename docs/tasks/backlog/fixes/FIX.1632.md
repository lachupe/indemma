---
id: "FIX.1632"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "A textured stone wall stands at 11502, 11503 and 11576 where the smooth blocks were"}
topic_plan: "self"
fast_check: "test_side_stones"
deep_check: "trial bake pictures of Tharbad and a field"
track: "House kit track"
landed: "9bcad782180f 2026-12-25"
landed_work: "a09462966099"
implementers: ["1c9c0a5b-a3d6-5222-8cf4-0f91579be282", "8a4720e5-4b8c-5511-b19f-daf42d23a017", "Graphics"]
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "day": "2026-12-25", "sha": "a094629660", "verdict": "land", "check": ["test_side_stones.py"], "source": "<storage>/topics/drystone-wall-1224/review.md, Fifth review", "landed": "9bcad782180f 2026-12-25", "topic": {}, "recorded_by": "unregistered"}
closed: "2026-12-25"
---

# FIX.1632 — The code-made low wall of smooth round stones (drystone_wall) still stands, round Tharbad's houses and elsewhere: replace it everywhere with a modelled, textured wall
## Goal and scope

Request: the user, 2026-12-24, on a Tharbad picture, sent by House kit on the board (266e905e8c8d): "On you last screenshot - I thought we got rid of this procedural wall! Assign this to graphics session" and "i always thought we wanted to replace it with better (even existing) models"
Outcome: no wall is built from separate drawn stones any more, in towns and in fields; the bake lays the installed textured wall model in its place. Line, height, openings, hidden ways and the give-way in side view stay
Depends on: the coming bake (merge/next-bake-1224-housekit); lands with the bake after it
Constraints: ADR 0331 (the bake names the model, the game only draws it), ADR 0454 (muted, worn), docs/contracts/bake-rules.md

Fact and owner: none new: which model a side's piece is stays with data/props/side_families.json and bake/side_pieces/side_stones.py (ADR 0331); the schema number of side_pieces.bin stays with side_pieces_file.py

## Acceptance

- Pictures of 11502, 11503 and 11576 show a textured stone wall, no smooth coloured blocks. NOT DONE: needs the trial bake.
- A rule test: the bake lays no `block` stones for a dry-stone or ruined wall, and what it lays shuts the same line and leaves the same openings. DONE: tests/test_wall_slopes.py (closed on slopes 0.2 to 0.8 and steps, no bramble, no stone in an entrance's gap), tests/test_side_stones.py, tests/test_old_side_bake.py.
- Triangles and instances of the walls, before and after, are recorded. DONE for near triangles and instances (Decisions and evidence); far levels and draw calls need Godot.

Capture rooms: 11502, 11503, 11576

## Validation

Python only, no Godot, no bake, on branch fix/field-wall-model-1632-1224 @ 75d7492374 (one module at a time): tests.test_wall_slopes, test_side_stones, test_side_pieces, test_closed_sides_look, test_side_sparse, test_side_compose, test_side_kinds, test_side_variants, test_side_families, test_side_frame, test_side_rim, test_side_houses_held, test_face_cover, test_old_side_bake, test_file_sizes, test_tools_conventions, test_fact_owners, test_side_chunks, test_side_rows, test_asset_list, test_room_changes: all OK.
Replay of the real ground under 392 old sound walls (rows of the old bake, one side each, the code's own course, stand and close_side): wall-model share under 0.8 on 0 sides (before 27), zero on 0 (before 6), bramble on 0 sides; 14930 south 0.40 to 0.94, 547 south 0.00 to 0.86, 16440 south 0.00 to 0.86, 123120 west 0.82 to 0.88, 610 east 1.00 to 1.00.
Not run: pictures of 11502, 11503, 11576, the trial bake, the game's draw smokes (side_draw_smoke needs side_pieces.bin re-baked), frame times, far-level triangles (made by Godot at load).

## Decisions and evidence

- Long module sinks at most a third of its height (SINK_MOST, side_pieces.py); short pieces keep the spec's 0.6. A failing stretch is laid again in short pieces at their own heights; rubble only where even a short piece cannot stand; drystone is never bramble, a ruin keeps the old bramble in the last two attempts only (the old code did the same). Decided by the Graphics fixer on the reviewer's brief (review.md, LAND AFTER).
- A stretch too short for a piece reaches into the wall beside it (lay_stone_wall beside), rubble only where neither neighbour is wall. In the real side plan the main-kind slivers are 15 across 490 dry-stone sides, all at a side's end beside a secondary of another kind; the reviewer's about 400 need the real side_pieces stage, which needs a baked piece store and was not run. After the change the replay lays 8 heaps in 2 sound sides, all from close_side's last fallback where even short pieces fail their footing.
- An old side_pieces.bin that names the block wall is refused by its schema number (side_pieces_file.SCHEMA and SidePieces.SCHEMA, both 3): no fallback drawing. Its two import sidecars for the short models were rewritten; they are in the asset store, not in git, and need a store push.
- New count, replay over 1690 old stone sides with the real block ground (long sides cut at 60 m): old 99,581 stone instances at about 48 triangles each (the figure of the earlier count) is 4.8M near triangles; new 10,235 instances (4,664 long at 3,059 triangles, 5,530 short at about 850, 41 heaps) is about 19.0M near triangles, 4.0 times, not the 2.1 times of the earlier count; instances 10 times fewer. Far levels (FarLevels) and draw calls not measurable here.

## Handoff / resume

Updated: 2026-12-24 UTC
Commit: fix/field-wall-model-1632-1224 @ 75d7492374 (the ticket text itself is a records commit)
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: the bake names the wall model; slopes in short pieces, slivers into the wall beside, old bake refused by schema 3
Validation: python tests green at 75d7492374; see Validation
Next action: the caller lands the branch; the model store pushes the two short .import files; trial bake pictures
Blockers / unverified: pictures, far levels, draw calls, the reviewer's about 400 slivers (need a baked piece store), frame time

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

## Note 2026-12-24

Lead's correction 2026-12-24 to the counts at 75d7492374: the '4.0 times the near triangles, 10,235 pieces' came from a replay that skipped the raising step and laid flat walls twice; the real bake lays them once. In the bake's order, over 1,690 replayed sides: 3,088 long, 1,916 short, 27 heaps, about 11.1M triangles with every opening counted as wall; scaled to the true wall length (16.8 of 24.6 km) about 7.5M against 4.9M, 1.5 times, all at the nearest level. Tip cfac4f6fc719eebce3cf27d4fa2d15ac0cef0c08, second look running.

## Note 2026-12-24

House kit delivered (board b7132f79a85e, 2026-12-24 12:20; its reviews still open, for the bake after nb1233): block E's house feat/tharbad-streets-1224 @ 4e4d4eaed7 (row space:the-inner-yard in data/house_kit/outer_crowns.json, no bake); low walls feat/tharbad-finish-1224 @ 4ef802ee98 (low-wall.glb, low-wall-short.glb). To do on a branch on top of the wall: the five block E sides held by the house, the six cut-stone sides by hand line and pair.

## Note 2026-12-24

Second look 2026-12-24: LAND AFTER. Screened sides (bramble behind a low wall) lose their wall on slopes: in work. Side file SCHEMA 4 (3 is taken by nb1233); merge main only after nb1233 has landed. Tharbad's eleven sides go on fix/tharbad-walls-1632-1224 on top.

## Note 2026-12-24

House kit withdrew block E's house 4e4d4eaed7 (board dbacb9096ed9, 2026-12-24 12:26): 11567 becomes a walled yard, wall 3.5 to 4 m round the cell, mansion inside, opening at 11509 north. The five block E sides keep their low wall until its final SHA. Low walls 4ef802ee98 stay.

## Note 2026-12-24

Bake accepted it for the bake after nb1233 (board be48dc82f8c7, 2026-12-24 12:34), with FIX.1546 and BAKE.186. For the merge, after nb1233 has landed: (1) also base on fix/side-pieces-one-schema-1224 @ 56353d7a74 (no reader of schema 2); (2) with SCHEMA 4 the preflight still tests the old world, so seven Python tests stop with OldSidePieces (way_window_gates 2, lone_arches_baked 2, open_world_kits, leaf_seat, exit_windows): they say 'needs bake' and skip on an older schema and run after the bake; no old reader (rule 5.11). Graphics does both in its branch, then sends the final SHA.

## Note 2026-12-24

Third review's findings fixed at fix/tharbad-walls-1632-1224 @ 32d05bd371 (no second filling of a screened wall; rule 5.15). 8 Python modules pass on the rented machine. Next, after nb1233 lands: merge, gate, recount, pictures, props push, final SHA to Bake.

## Note 2026-12-24

At the final merge take Tharbad's low walls from House kit's reviewed final SHA of feat/tharbad-finish-1224 (7424d69905 on 12-24, 420 and 228 triangles, same sizes), not 4ef802ee98; the same merge brings block E's yard wall once House kit sends it.

## Note 2026-12-25

fix/tharbad-walls-1632-1224@cad544d801: main merged after nb1224c, rule renumbered 5.16; waits for packs on the rented machine, then Python tests, gate, pictures

## Note 2026-12-25

2026-12-25: fix/tharbad-walls-1632-1224@b07df08145: own Python reds fixed (one is_way in bake/shared/edge_way.py, tests/old_bake_support.py skips shipped-file tests on an older side_pieces schema only); full Python rerun ordered on the rented machine.

## Independent review 2026-12-25 · ab107e23a4 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: sonnet
- day: 2026-12-25
- sha: ab107e23a4
- verdict: land
- check: test_wall_slopes.py, test_side_families.py, test_side_stones.py
- remaining: Pictures of 11502, 11503, 11576 on the bake's own world (11502 west is a house side now); block E's yard wall from House kit
- source: <storage>/topics/drystone-wall-1224/review.md, Fourth review
- recorded_by: 1c9c0a5b-a3d6-5222-8cf4-0f91579be282

## Note 2026-12-25, gate on House kit's merge

fix/tharbad-walls-1632-1224 @ a094629660 contains land/housekit-next-1225 @ 3c23954bda; candidate for merge/bake-1225. way_object_smoke's made-up
cover now uses the pieces the bake lays. Red until baked, all from the side file's schema 3 to 4: side_draw_smoke, side_dial_smoke,
side_one_drawer_smoke, most likely borders_smoke; ceilings_smoke and props_smoke run over their time because SidePieces.of() reads and refuses the old
file again on every query (35 rooms 119 s against 2.6 s). Proposal, not done: remember the refusal, and say it once in the log.
After the bake: these six green, pictures of 11502, 11503 and 11576.

## Independent review 2026-12-25 · a094629660 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- day: 2026-12-25
- sha: a094629660
- verdict: land
- check: test_side_stones.py
- source: <storage>/topics/drystone-wall-1224/review.md, Fifth review
- recorded_by: unregistered

## Note 2026-12-25

Baked main (side_pieces.bin schema 4) counts: block=0 (was 102,218 stones, ~4.9M near tris). Replacement field_wall + field_wall_short: 3,438 instances (1,421 long field_wall @ 3,059 tris = 4,346,839; 14 tharbad_low_wall @ 420 tris = 5,880; 984 short_a @ 851 = 837,384; 1,019 short_b @ 848 = 864,112), total 6,054,215 near triangles (1.24x old, 30x fewer instances). Pictures of 11502, 11503, 11576 verified good (<storage>/topics/tharbad-1632/after-bake.png). Waiting on 7 post-bake smokes on main.

## Note 2026-12-25

All 7 post-bake smokes PASSED on main @ 2c724ad95f (vast-9950x, <storage>/topics/tharbad-1632/after-bake-tests-1225.log): side_draw_smoke, side_dial_smoke, side_one_drawer_smoke, borders_smoke, ceilings_smoke, props_smoke, way_object_smoke.
