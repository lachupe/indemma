---
id: "MAPEDIT.1142"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e0719365937404e2780bca3f359ac9a1"
requested_at: "2026-11-20T01:21:20Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1142 — rise the level of this room, like higher then southern one at least

## Request and captured context

```json
{
  "context": {
    "current_room": "15279",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15279"
  },
  "created_at": "2026-11-20T01:21:20Z",
  "description": "rise the level of this room, like higher then southern one at least",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e0719365937404e2780bca3f359ac9a1",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -150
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
          -150,
          24.6535320281982
        ]
      },
      "key": "mume:16490480",
      "map_id": "15279",
      "mmapper_cell": [
        377,
        -150,
        0
      ],
      "name": "Mountain Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:21:50.229Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## fix/ground-bumps 2026-11-22 (A9 ground bumps worker)

Cause: Mountain Trail 15279 stood 114.6, 2.6 under The Redhorn Pass 15257 (117.2) south of it; nothing asked it higher (the words: a narrow trail off the pass between rock walls rising west and north). Fix (hand, branch fix/ground-bumps): HS.707, 15279 at least 1.0 over 15257. 15257 itself (and its tree) stays FIX.596's (fix/verifier-doors-ground); HS.707 only orders 15279 over it. Shows after the landing bake (solve). Undo: drop HS.707. Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Unsure the room was raised: from 15279 looking south the ground runs level or rises towards the southern room, and a bare black box (the portal) stands free on the path.

Look at: 15279-side-south, 15279-play-south: the two rooms' heights

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1142/15279-play-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1142/15279-side-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1142/15279-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.1142/15279-close.png

## fix/bumps-2 2026-11-22 (after the verifier's fail on ef78fe98e)

Cause of the fail: HS.707 held (heights.json statements; 15279 113.7 over 15257 112.4) but only by 1.0 after FIX.596's Redhorn lines lowered the pass (15257 117.2 -> 112.4), which reads level. Fix: HS.707 by_at_least 1.0 -> 3.0 (a clear step up, under the walk's rough step 4.6). Shows after the landing bake (solve). Status: at the gate, hand-over to the coordinator (not done).

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Still not readable as raised: looking south the ground runs level or rises to the southern room, the bare black portal box still stands free on the path, and white triangular snow shards stick out of the slope.

Look at: 15279-side-south, 15279-play-south

Pictures:
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1142/15279-play-south.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1142/15279-side-south.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1142/15279-overview.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.1142/15279-close.png
## fix/bumps-3 2026-11-22 (after the verifier's fail on 4b17906d8)

Checked the 4b17 bake: HS.707 at 3.0 held (heights.json: 15279 113.69 over 15257 110.38, +3.3). The picture's other faults are not ground: the black box is the Old Orc Caves' door at 15279's east side (world.json doors: space:the-old-orc-caves, 15279 east), drawn as a free-standing cave box on the path instead of set into the "sheer rock face" east; the white shards are snow cover (FEAT.86). No change on fix/bumps-3; for the entrances and snow owners.
## fix/reds-c 2026-11-22: the door into the Old Orc Caves (15279 east)

Words: 15279 "rock walls rising high to the west and north. To the east you notice a sheer rock face"; 15280 A Cave Entrance "A solid slab
of stone blocks the way to the west". The hand (layout_hand mume:16490480) asks a rockdoor face at half size set into that face, and the
land is there: Caradhras stands 35-39 over the trail from the side line (land_hand LH.H1 check land_at_least 150 at 378,-150). Ladder step 1
(the neighbour's cliff) holds, but the bake refused it: data/world/mouth_seats.json `buildings` 15279:east `unlaid` "would make a cliff of its
own (0.0 up, 38.9 down)": building_fronts.lay() held a rock door's recess to a rock face's own height (rim_most("rock_face")), so a door cut
into a higher face was never laid and the game drew the door free on the path. Fix (bake/building_fronts.py): a rock door's allowed face is at
least as high as the land already stands over the floor within the terrace's reach (the face it is cut into is not one of its own). Rule
test test_a_door_in_the_rock_is_cut_into_a_face_however_high_it_stands (red before). Dry run of lay() on the shipped land of main 4b17906d8:
before `unlaid ... 38.9 down`; after laid, cut_most 38.94, fill 0. NEEDS THE LANDING BAKE; pictures after it (15279-side-east, -play-south).

## fix/reds-c 2026-11-22: the release verify of s1122h (E21)

The landing bake s1122h laid the door (cut_most 38.03) but `--verify`'s E21 (verify.mouth_rims()) still capped the rim at a rock face's
height: `1 over ['15279:east 0.0/38.9']`. One rule now: the seating step writes the row's `face` (building_fronts.face_of(): the land over
the floor within the terrace's reach before the cut) and building_fronts.rim_of(set_into, face) is both the step's and the verify's cap; a
row with no face, or a front not set into a cliff, keeps the strict cap. Rule test (test_a_door_in_the_rock_is_cut_into_a_face_however_high_it_stands):
the verify green with the row's face, red without. Offline on the failed bake's land (release-keep/20261122-075448.2CQ5/land): as baked
`['15279:east 0.0/38.9']`; with face 38.94, `[]`.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Looking south the room still does not read as raised, and the Old Orc Caves door is still a bare black box standing free on the trail in side-south/play-south (only the close view shows a small dark opening in a rock). White snow shards still stick out of the slope.

Look at: 15279-side-south, 15279-play-south

Pictures:
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1142/15279-play-south.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1142/15279-side-south.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1142/15279-overview.png
- <storage>/ticket-shots/s1122i-a/MAPEDIT.1142/15279-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/reds-c gone (2026-12-01); back to the open pool.

## Root cause (2026-12-02)

Covered by FIX.798 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 15279 floor 119 vs 15257 115.75; HS.707 Owed: a picture after the next bake (guard: statement HS.707 only).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
