---
id: "FIX.998"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "e06167362203 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.998 — 113197 (a camp of tents and a ruined shed): the room group is drawn as flat olive rectangles cut sharply from the land, with dark blue squares under the tents and the shed (floors missing or in a water or void colour)
## Goal and scope

The user, 2026-12-08, on the FIX.969 redo picture `<storage>/fix969/redo/marked-113197-top.png` (24 m top view): "ground is broken". Room 113197: the group of rooms is drawn as flat olive rectangles sharply cut from the land around them, with four DARK BLUE squares (under both tents, under the ruined shed, one empty one on the east side): floors missing or drawn in a water or void colour.

First check (the Bake coordinator's word): is it only the laptop's capture checkout (a stale world, no native core), or the shipped world? One view of 113197 on the test machine settles it; the test machine is busy with the PERF.38 GPU proof, so it waits for the proof's end. If it is the shipped world: find which floor kind or plate is drawn blue and fix its owner; if it is the capture checkout: say so here and close.

Fact and owner: the floors of a room group (`RoomGround`, the plates); to be named by the diagnosis.

## Acceptance

- 113197 and the rooms beside it are drawn with floors in land or ground colour, no blue squares, edges blending with the land.
- The same check holds for the other room groups of this kind (a rule on the world, not on this room).

## Validation

A view of 113197 on the test machine (the shipped world), then the fix's own rule test; pictures by the verifier.

## Covers

| request | room | the user's words | picture |
|---|---|---|---|
| c4a630448ffc72babc4c5b0b47c6e246 (2026-12-10, the user's install 86c4c606) | Old East Road 5942 | "terrain under the model is missing" | `<keep>/finds/request-pictures/c4a630448ffc72babc4c5b0b47c6e246.webp` |
| 63fa2b3d0611567a8ebb38ea1e6986c7 (2026-12-10, the user's install 86c4c606) | Olly's Tavern 3906 | "broken walls, ground and space to the west" | `<keep>/finds/request-pictures/63fa2b3d0611567a8ebb38ea1e6986c7.webp` |

5942: the half-timbered house north of the Old East Road stands on a flat dark-blue rectangle (four cell squares, dashed seams)
cut sharply from the grass, no land drawn under or around the model: the same class as 113197's dark-blue squares under the tents
and the shed (a room group's floor missing or drawn in a void colour where a model stands).

## Decisions and evidence

- Picture: `<storage>/fix969/redo/marked-113197-top.png` (development, laptop checkout, main 44a01ac9f). Related: FIX.969.

## Handoff / resume

Updated: 2026-12-10 (CET)
Commit: branch fix/terrain-under-models (see the pushed SHA in the hand-over)
Implemented: the cause, found by a window probe on the stored world (discovery off): the rooms under a house model (113197's
Large_Tent rooms 113200/113201 and Ruined_Cabin 113199; the user's 5942 house, space:a-musty-old-room 6164-6169, Tudor_Cottage)
are plates the land is cut for (land.owned_cells: whole cells; partial plates: plate_cuts), but the window hides their Ground
while the body is outside (MapWindow.update_owners(), turf_walled: the lid stands a turf model). Nothing drew: the clear colour.
The ground owner record said "room when seen" there. One rule now: bake/ground_owners.py drawn_when(): a room under a house
model (the layout's building with a roof house model, the same the window's MapRoof reads) draws its ground only
inside:house:<key>, never under a model that keeps the body outside; bake/land_inputs.py plates_of() cuts in the bake only the
plates drawn whenever seen, the others go to land_inputs.bin `held_cuts` (version 2); the game cuts a held rect only while that
room's Ground is drawn (WorldTerrain.follow_held_floors()) and the detail mask no longer marks such a room
(GroundTextures.update_detail(), the second place that left the land out). Facts row land.owned_cells updated.
Validation: tests/test_ground_owners.py (a room under a model, a group of rooms with models, a closed model, a frame's house
room; no point the land owns is cut from it in any state), tests/test_land_inputs.py; tests/drawn_ground_smoke.gd now counts a
house room as drawn only while the body is inside: on a land_inputs.bin rebuilt locally from the stored world, 104 world points
cut with nothing drawn before (old cuts), 0 after. Census: 26 world storey-0 plate rooms under house models (11 places).
Next action: the bake (land_inputs.bin version 2; the old file is refused by the game until then), then views of 113197 and
5942 from outside and inside a house.
Not run: the window probe of the held cut and the detail mask in the game (outside the house and inside 6164): a package held
the test machine; the bake's views decide (5942 orbit from the road, 6164 inside, 113197 top view).
Blockers / unverified: the same class in frames (49 rooms under house models drawn in a frame: InstanceSurround/frame land cut
them unconditionally) is not fixed here; with discovery on, a plate room not yet entered is not built and its land cut stays
(another case of a cut that ignores whether the room draws). The flat olive rectangles of 113197's miniature (its rooms drawn as
plates, the miniature not "on land" because of its cellar) are not changed.

Review round 2026-12-11 (Codex review, review-terrain.md in the storage folder; verdict hold; answers by finding):
- One rule for the rooms a house model may hide (fact house.model_over, new row): the layout's roof facts carry `model_over`
  (MapBuildings.model_over(): a Shire smial or a named house model); MapRoof tries build_turf_model() only there, and
  ground_owners.modelled_rooms() reads the same flag. The pool pick stays a run-time fit, so the record says "may hide": such a room
  owns its rect only while its floor draws (WHEN `floor:<room>`; `inside:house:<key>` and the keeps_inside branch are gone: a model
  that keeps the body out never shows the floor, a pool pick that fails shows it whenever seen; the land follows either).
- The held cut follows the floor, not the Ground container: MapRoomView.floor_drawn() (Ground/TerrainSurface visible in tree, so a
  floor seen through to its cellar is not drawn).
- No 16-rect budget for held rooms: follow_held_floors() and the "held" rect set are deleted; the detail mask (GroundTextures
  update_detail(), budget-free, the path every near plate takes) marks a held room only while its floor draws
  (GroundTextures.left_to_land()); its key carries the drawn held floors. land_inputs.bin v2 names the rooms (`held_rooms`), no rects.
  A room under a model that keeps the body out is held too (the review's ground_textures.gd:242 finding).
- A land_inputs.bin the reader refuses (another version, missing) stops the map load with a message (BakedMapLoad.open_map, when
  the surface fits the map: "... the world was baked for another client; bake it again"); far_tiles.gd reports the same refusal.
- drawn_ground_smoke: an unreadable land inputs file fails; the world part runs with the held floors hidden and drawn and decides
  the held cut by GroundTextures.left_to_land(). tests/held_floor_land_smoke.gd (fast) holds floor_drawn(), left_to_land() and the
  version refusal on made-up input.
- test_ground_owners: the land is computed from the exported inputs and a window rule of its own (seen, model standing or not,
  body in or out, keeps_inside), never from the record's owner; discovery-on states (a held room not yet seen); a held room cut for
  good is shown to be a hole.
- Filed: FIX.1069 (seen:<room> plates cut for good before the room draws: discovery, streaming), FIX.1070 (frame land under a house
  model: InstanceSurround). FIX.962's note corrected (its hollow is two other rooms in space:bree's frame, unprobed).
Not run here: the map-tier drawn_ground_smoke (the worktree's world is land_inputs v1 and its layout has no `model_over` until the
bake; no bake by a worker). Needs the bake: the layout step (roof facts), ground_owners, land_inputs.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (e061673622 2026-12-11 FIX.998 review: one rule for the rooms a house model may hide; their l); not re-verified by picture.
