---
id: "FIX.1289"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
worker_size: "medium"
verification: {"visual": "No dark square ground round the huts from 13228 and 13230, east side included"}
topic_plan: "self"
fast_check: "tests/held_floor_land_smoke.gd, the one-storey instance"
deep_check: "Pictures of 13228 and 13230 and two other villages"
landed: "43dd80cfeb61 2026-12-22"
landed_work: "1565c3f21482"
requests: ["MAPEDIT.1390", "MAPEDIT.1471"]
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 01", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["held_floor_land_smoke"], "source": "storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "43dd80cfeb61 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
visual_proof: {"landed": "43dd80cfeb61 2026-12-22", "scope": "233e27f2e84e46cbf22dc0486dd8f6030df77020e71c9ced75a333e77fea4582", "cameras": ["13230|5003.22:79.6:2493.93:1.6:44", "13228|5012.28:9.36:2366.86:192.4:14.3"], "pictures": ["<keep>/finds/after-pictures/FIX.1289/f0d1714637a3aa4f8f37e717a91373c37be55f28f26c145f65a158d1505de4b6-2026-12-24-13230-player.png", "<keep>/finds/after-pictures/FIX.1289/bbb9e678031e042f0cb370d052a3111f1f1ef676438ac259b9512ced45eef0a3-2026-12-24-13228-player.png", "<keep>/finds/after-pictures/FIX.1289/e2544215506c50cb1d532fdcacc4dd315d28526bb962b8c3738d393faf07d1d5-2026-12-24-13228-overview.png", "<keep>/finds/after-pictures/FIX.1289/b54fb68e4e09e1d11eb872f9cea68b895c96b96a55fb60abfbda795a95822f10-2026-12-24-13230-overview.png", "<keep>/finds/after-pictures/FIX.1289/5f53b8aa8b467bd9c3abb4595a67865145c298ffeacc9133fb99b3ed22efd4c6-2026-12-24-17233-play-north.png", "<keep>/finds/after-pictures/FIX.1289/2509d00730827ea247f0d3e2c9ec555eb1b2cb9448b0719394d3a554a56ffb28-2026-12-24-17233-play-south.png", "<keep>/finds/after-pictures/FIX.1289/31e7925128f356b52e067e06ca2b508030c56bdb5a5df2013ddbf3bca9529d4f-2026-12-24-17233-overview.png", "<keep>/finds/after-pictures/FIX.1289/46d2e5046bb5d2b942228080a866b5065de1f1bc105b61010f3d290132c9dfdf-2026-12-24-17233-close.png", "<keep>/finds/after-pictures/FIX.1289/e60d6bddf02f395421569fa38aa74522a0d9fee81cb1362152efd90a44c9b46e-2026-12-24-13964-play-north.png", "<keep>/finds/after-pictures/FIX.1289/ad0e779d417716138de05690e74c9f2b0660e47c84abb331a86242664e73bc9a-2026-12-24-13964-play-south.png", "<keep>/finds/after-pictures/FIX.1289/0154211e66ad1ec259f2349f322a9cf56499ebd1dcd8f1bec7e1f7950bdf1c9d-2026-12-24-13964-overview.png", "<keep>/finds/after-pictures/FIX.1289/ae6b17ae5230d375a551964bcbebb02566c8c9b4910c656881fd5440abe0e272-2026-12-24-13964-close.png"], "condition": "No dark square ground round the huts from 13228 and 13230, east side included", "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: the round huts in 13230-player.png, 13228-player.png, their overviews, 13964 and 17233 sit on the village's own dirt, grass or paved ground with no dark square cell ground around the round models"}
closed: "2026-12-24"
---

# FIX.1289 — Instance huts: the hut rooms' square cells show as dark slate ground round the round house models (Dunlending village, MAPEDIT.1390, MAPEDIT.1471)
## Goal and scope

Request: the user in the Dunlending village (space:dunlending-hut, an instance): MAPEDIT.1390, 2026-12-08 at the Village Circle 13230: "again, broken ground under the huts. This time in an instance" (accepted broken 2026-12-17: "Still broken"); MAPEDIT.1471, 2026-12-17 at the Entrance to a Village 13228: "ground is still broken".
Outcome: inside an instance, a room drawn under a building model (rooms.json `house_model`, here res://assets/props/meshy-next/Dunland_Round_House.glb) shows the instance's own ground round the model, as the world does for a house on its land (fact room.house_floor), never the room's square cell in another colour round a round model.
Depends on: none. Related: FIX.1008 (the 2026-12-08 pack that listed MAPEDIT.1390), the building join (MAPEDIT.1471's second ask, in the same village).
Constraints: AGENTS.md principle 1 (the class: every instance with building models, not this village).

Fact and owner: room.house_floor (owner src/shared/map/map_layout.gd:house_floor, which today speaks of the world's land and a miniature only); check `tools/facts.py who house_floor` before deciding.

## Acceptance

- From 13228 looking south (the request picture's view) and from over 13230, the ground round each hut is the village's sand or the instance land, with no dark square cells round the huts or along the east side.
- The same in another instance with building models (pick one from rooms.json rows with `house_model` inside a space).

## Validation

A fast smoke on a made-up instance with one room under a house model: no square plate of the room's floor shows past the model's footprint; captures of 13228 and 13230 after the package bake.

## Decisions and evidence

Seen 2026-12-19 (the MAPEDIT 1471/1470/1465 worker) in both request pictures (keep/finds/request-pictures/MAPEDIT.1390.webp, MAPEDIT.1471.webp): dark slate-blue rectangles exactly the size of the hut rooms' cells (13227 and 13229 on the west, 13231, 13393 south, 13233-13235 east), the round huts standing in them; the sand of the open rooms stops at their edges.
Leading guess, not proved: these are the hut rooms' own floor plates (INDOORS, closed stone), drawn square because inside an instance the room under a house model is not a house floor (MapLayout.house_floor() -> ground.house(): the baked `H` is laid for the world's land and miniatures only), so the room keeps its plate where the world would level the land under the model. A capture with the floor plates hidden decides it.

## Handoff / resume

Updated: 2026-12-19 (Europe/Berlin)
Commit: none
Implemented: nothing
Validation: none
Next action: one capture of 13228 (orbit south) on main to confirm the plates; then the house floor for instance rooms
Blockers / unverified: the cause is a guess from the pictures and the code

## 2026-12-21 Smoke case pushed, Godot runs and pictures waiting

Branch fix/1289-instance-hut-floor-1221 at fa6630a269, only tests/held_floor_land_smoke.gd changed, no product code. Cause: the slate was a hole, not a floor plate. The room's own Ground is hidden under a house model and one-storey frames had no frame land, so the cell was cut through. Already fixed on main by 881040ae51 (FIX.1070, held rooms; follow-ups 254501893a and 487f159f15; 1d18760072 only changes the record) and ace0344461 (land for every frame with a surface room). With ace0344461's rule undone in memory, two tests in tests.test_frame_land and one in tests.test_hand_face_lines go red; with FIX.1070's bake half undone, one in tests.test_ground_owners goes red. The runtime half was read, not run. Ran green: test_frame_land, test_hand_face_lines, test_ground_owners, test_land_inputs, test_gate_syntax, test_file_sizes, test_tools_conventions. Waiting for Godot, never run: held_floor_land_smoke with the new one-storey case, plate_cut_smoke, frame_land_made_up_smoke, instance_surround_smoke, then quick_gate.sh --landing. The lost house models at 13233, 13234 and 13235 are FIX.1324. The ticket stays open until the user has accepted the pictures of main.

## Capture

Capture rooms: 13228, 13230, 17233, 13964
Look at the ground round every hut, the east side of the village included.

## 2026-12-22 Second cause found: turf apron under hobbit house models, waits for map_roof.gd

Not fixed, no product code changed; plan: plans/FIX.1289-hut-patch.md in the stabilize-1221 topic folder. The Dwaling patch is the TurfApron piece of the legend home Rael's Alcove (space:rael-s-alcove, room 114952, south of 17235, so south-east of the square; the view looks south). MapRoof.build_turf_model() lays it because the house is a smial and on_house_floor() is false for a pool model and for every instance room; its colour is Smial.TURF #666b5a because 17235 is paved. The frame's land lies under it. By baked data and a Python model fit, 22 houses (24 rooms) in 13 instances show such an apron to another room of their frame; none lacks land. 17237 and 17239 have it too. Fix: no apron where the frame has land, in src/runtime/rooms/map_roof.gd (held by House Kit) with the parent frame passed by legend_house.gd; widening house_floor alone would miss Rael's Alcove. No bake. 13964 is another matter: its huts are not smials and have no apron, and the pale squares are the open FIELD rooms' own ground (13964-13969). Views to prove the fix: 17233:orbit:180:0.8:50, 17235:orbit:0:0.8:50, 119749 and 2444. Nothing was run in Godot.

## Pictures 2026-12-22

Nine settled pictures of main f8f05de054 (<storage>/topics/stabilize-1221/shots/FIX.1289/sheet-retakes.jpg): no dark square round any hut from 13228 and 13230, east side included; 13964 clean too. The patch under the Dwaling house is another cause: FIX.1410. Left: the smoke's Godot run and the user's acceptance.

## The user's answer 2026-12-22

Asked with shots/FIX.1289/sheet-retakes.jpg (main f8f05de054): is the ground in the hut villages right now? The user: "3 looks good". Accepted. Left: the smoke's Godot run and its landing.

## Request link 2026-12-22

both of the user's reports are the ticket's request (requests MAPEDIT.1390, MAPEDIT.1471)

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 01

- reviewer: Stabilize evidence review, Sonnet worker list 01
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: held_floor_land_smoke
- source: storage/topics/stabilize-1223/verdicts-01.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1289/f0d1714637a3aa4f8f37e717a91373c37be55f28f26c145f65a158d1505de4b6-2026-12-24-13230-player.png
- <keep>/finds/after-pictures/FIX.1289/bbb9e678031e042f0cb370d052a3111f1f1ef676438ac259b9512ced45eef0a3-2026-12-24-13228-player.png
- <keep>/finds/after-pictures/FIX.1289/e2544215506c50cb1d532fdcacc4dd315d28526bb962b8c3738d393faf07d1d5-2026-12-24-13228-overview.png
- <keep>/finds/after-pictures/FIX.1289/b54fb68e4e09e1d11eb872f9cea68b895c96b96a55fb60abfbda795a95822f10-2026-12-24-13230-overview.png
- <keep>/finds/after-pictures/FIX.1289/5f53b8aa8b467bd9c3abb4595a67865145c298ffeacc9133fb99b3ed22efd4c6-2026-12-24-17233-play-north.png
- <keep>/finds/after-pictures/FIX.1289/2509d00730827ea247f0d3e2c9ec555eb1b2cb9448b0719394d3a554a56ffb28-2026-12-24-17233-play-south.png
- <keep>/finds/after-pictures/FIX.1289/31e7925128f356b52e067e06ca2b508030c56bdb5a5df2013ddbf3bca9529d4f-2026-12-24-17233-overview.png
- <keep>/finds/after-pictures/FIX.1289/46d2e5046bb5d2b942228080a866b5065de1f1bc105b61010f3d290132c9dfdf-2026-12-24-17233-close.png
- <keep>/finds/after-pictures/FIX.1289/e60d6bddf02f395421569fa38aa74522a0d9fee81cb1362152efd90a44c9b46e-2026-12-24-13964-play-north.png
- <keep>/finds/after-pictures/FIX.1289/ad0e779d417716138de05690e74c9f2b0660e47c84abb331a86242664e73bc9a-2026-12-24-13964-play-south.png
- <keep>/finds/after-pictures/FIX.1289/0154211e66ad1ec259f2349f322a9cf56499ebd1dcd8f1bec7e1f7950bdf1c9d-2026-12-24-13964-overview.png
- <keep>/finds/after-pictures/FIX.1289/ae6b17ae5230d375a551964bcbebb02566c8c9b4910c656881fd5440abe0e272-2026-12-24-13964-close.png
