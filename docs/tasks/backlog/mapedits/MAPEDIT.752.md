---
id: "MAPEDIT.752"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "581edafc5cb985a30a26b5b0faef6799"
requested_at: "2026-11-14T16:45:59Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.752 — please, remove the "peaks" north west and also a bit east. I mean directly in the nearest vicinity o

## Request and captured context

```json
{
  "context": {
    "current_room": "38005",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "38005"
  },
  "created_at": "2026-11-14T16:45:59Z",
  "description": "please, remove the \"peaks\" north west and also a bit east. I mean directly in the nearest vicinity of this room. The room I stand in must be the highest point",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "581edafc5cb985a30a26b5b0faef6799",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -158
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          377,
          -158,
          41.3586959838867
        ]
      },
      "key": "mume:1829749",
      "map_id": "38005",
      "mmapper_cell": [
        105,
        -240,
        0
      ],
      "name": "Upon the Peak of Zirakzigil"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:46:05.418Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Looked (main 6ff034652; picture t752-38005.png, tools/land_features.py, the fine grid): Upon the Peak of Zirakzigil 38005 (floor 190) has deathtraps (Above the Clouds 38006 E, 38007 W, 38008 N) on three sides, each a death drop of 12 (bake/side_facts.py death_facts()); no catalogue feature. The land over the floor is in the room's own cell: its north band is a tilted plane, 193.5 at the north-west corner falling to 186.5 at the north-east, with a notch down to 180 where the north drop cuts in, and the drops' rims beyond the west and east edges hold at 190 for a point or two before falling (the "peaks north west and a bit east"). That is the planes stage's plane of a peak room ringed by death drops (room_planes / the death drops' strips), code, not a hand line; no hand knob caps land inside a room's own cell. Not fixed here: proposed as its own FIX (a room's plane never rises over its floor beside a drop; the drop's lip starts at the room's edge).

Measured 2026-11-22 (coordinator asked for the code cause, offline, no bake): in bake/planes_region.py stand_areas_step a natural room keeps a flat core of CORE_KEEP points and gives the rest of its cell up on every side that carries a face (here the three death drops); the given-up points are free in membrane_step, which solves r = h - B, so they follow the prior B (the mountains' relief) and rise over the floor where nothing holds them (38005's north-west 193.5). A fix (clamp a room's free cell points with no up target to its plane) is a map-wide change: on the shipped world (heights.json + height_fine.bin, cores on the land, points nearest a side with no higher neighbour and no up fact) 8183 of 21068 rooms have land over the floor by more than 0.5 in their own cell, 2048 by more than 2, 820 by more than 4, 231 by more than 8 (e.g. 8764 +42, 8494 +33, 8512 +33, 14655 +31, 8232 Mountain Peak +22; 38005 +3.5). An estimate (no planes inputs dump without a bake); stopped for the coordinator's call before coding it.

Narrower measure 2026-11-22 (the coordinator: cap only the given-up points of a room's own cell beside its down faces and death drops; not written): points of the cell nearest a side that is a death drop or a down fact, or faces a neighbour lower by more than step_max 2.4, and no up side. 2222 rooms over the floor by more than 0.5, 588 by more than 2, 220 by more than 4, 63 by more than 8 (top: 8764 +42, 8266 +26, 8443 +19, 110400 +18, 2166 +18, 113151 +17, 7893 +17, 8700 +17, 8701 +16; 38005 +3.5). Pictures (off-screen, ../storage/ground-bumps/main2 on arch): 8764 In a Deep Gully is rightly high (its canyon walls east, north and west; the measure catches the walls' corners nearest its lower south side: a false positive of canyon walls); 8512 Gloomy Valley rightly walled (sandstone valley sides; not in the narrow list); 14655 Green Moors looks a real defect (a large bare rock mass rises inside the moor's own cell to the south-east, 22.7 -> 50+; not in the narrow list, its high side is not a down side); 8494 South of the Trail doubtful (stands in a slot of sheer grey walls, the north side toward the lower trail walled +15; the words have mountains all round); 8232 Mountain Peak doubtful (a snow peak plateau, the south-east corner of its cell rises to 189 over 167; the words put the higher top to the north). A narrow cap would have to leave canyon walls (land_trench bodies) and word cliffs alone. Not coded; the coordinator decides with the user.

Fix 2026-11-22 (coordinator's decision: hand fix, no cap): data/overlays/massifs.json MS.2, the peak's cell one plateau at 38005's own plane (190), sheer cut faces down to the three death drops, the walked way south to Durin's Tower 38004 kept (tools/massifs.py, the planes stage). Shows after the landing bake (planes). Undo: MS.2 "off": true or remove it. The class is FIX.607 (census, not built). Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 38005 is still not the highest point: snowy peaks and slabs rise above the room to the north-west and west (side-north, side-west) and round it in the close view.

Look at: 38005-side-north, 38005-side-west, 38005-close

Pictures:
- <storage>/tmp/shots-ef78-b3/MAPEDIT.752/38005-play-north.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.752/38005-play-west.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.752/38005-side-north.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.752/38005-side-west.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.752/38005-overview.png
- <storage>/tmp/shots-ef78-b3/MAPEDIT.752/38005-close.png

## fix/bumps-2 2026-11-22 (after the verifier's fail on ef78fe98e)

Cause of the fail: MS.2 was applied (data/world/massifs.json: MS.2, 31 cut edges), but a massif lays each room's plateau on the room's own plane, and the stage had tilted 38005's plane (190 at its middle, 193.5 to 186.5 across the cell, 0.5 a unit down east); the tower's seat (mouth_seats 38005:south, level) flattened only the south part. So the north band stood as before, the snowy wedge west and north-west in the pictures (in 38005's own cell; 38007's east column at 193.5 is the same plane across the wandering line). Fix: tools/massifs.py takes an optional `flat` (each room's plateau level at its floor), with a unit test (tests/test_massifs.py Flat); MS.2 flat true. Shows after the landing bake (planes). Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: snowy slabs and rock peaks still rise above the room to the north-west and west and ring the tower in the close view; 38005 is not the highest point.

Look at: 38005-side-west, 38005-side-north, 38005-close

Pictures:
- <storage>/tmp/shots-4b17-b3/MAPEDIT.752/38005-play-north.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.752/38005-play-west.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.752/38005-side-north.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.752/38005-side-west.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.752/38005-overview.png
- <storage>/tmp/shots-4b17-b3/MAPEDIT.752/38005-close.png
## fix/bumps-3 2026-11-22 (after the verifier's fail on 4b17906d8)

Checked the 4b17 bake: MS.2 with flat reached it (data/world/massifs.json MS.2, 40 cut edges) and changed nothing in 38005's cell. The release's stage snapshots (release-keep 20261122-075448, world run) show the north band made in 07-planes.tiles (190 flat at 06-write, 193.5 to 186.5 after the tiles) and untouched by 08-planes.massifs; the tile outcome (planes1 tile_344_378_-188_-154) shows why: room_planes gave 38005 the plane (190, -0.49, 0) and its stand area covers the cell's rows 0-5 at that plane; a massif keeps a room's own stand area as solved, so `flat` (plateaus outside the stand) had nothing to do. Fix (fix/bumps-3): HS.716 `at` 38005 190 (the horn LH.H2's seat height): a hand statement's room is held in the planes stage at its floor with its plate's tilt, which is (0, 0); offline room_planes.solve on the 4b17 inputs with 38005 held gives (190.0, 0.0, 0.0). Shows after the landing bake. Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: rock peaks still rise above the snowy plateau round 38005 to the north and north-west in the close and play views; 38005 is not the highest point. 38005-side-west is taken from inside a rock.

Look at: 38005-close, 38005-play-north

Pictures:
- <storage>/ticket-shots/s1122i-a/MAPEDIT.752/38005-play-north.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.752/38005-play-west.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.752/38005-side-north.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.752/38005-side-west.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.752/38005-overview.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.752/38005-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/bumps-3 gone (2026-12-01); back to the open pool.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. HS.716 at 190 is baked; highest land within 8 cells is 190.12 (one point 0.75 cell away), 200 crest is 10 cells north. The verifier fail was rock peaks, which land heights do not cover. guard: none Owed: a picture after the next bake (MAPEDIT_752:38005:orbit:200:0.5:120 and MAPEDIT_752_2:38005:orbit:315:0.4:120).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
