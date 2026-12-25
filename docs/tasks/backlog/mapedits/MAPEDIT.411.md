---
id: "MAPEDIT.411"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ab7b512fa8dd451891ac4f33e996b479"
requested_at: "2026-11-07T01:14:56Z"
covered_by: "FIX.375"
landed: "be9342e04fb9 2026-12-23"
landed_work: "1df67937b98f"
asked_user: "2026-12-24 be9342e04fb9 1a5809c85bb49223 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.411 — no exit south and west

## Request and captured context

```json
{
  "context": {
    "current_room": "11432",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11432"
  },
  "created_at": "2026-11-07T01:14:56Z",
  "description": "no exit south and west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ab7b512fa8dd451891ac4f33e996b479",
  "rooms": [
    {
      "authored": {
        "centre": [
          236,
          -169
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
          236,
          -169,
          -0.14112389087677
        ]
      },
      "key": "mume:12286152",
      "map_id": "11432",
      "mmapper_cell": [
        236,
        -169,
        0
      ],
      "name": "Amid the Tall Grasses"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "91f1a1f4",
    "world_key": "",
    "received_at": "2026-11-07T01:38:41.029Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Triage 2026-11-07: a bug, not a hand fix: FIX.375.

Triage 2026-11-07 (map-edit coordinator): covered by FIX.375 (open); stays open until that fix lands.

## Fix 2026-11-22 (branch fix/miniature-walls, walls worker)

Cause: the bake's land pass took the walls of rooms the edge table lays in a frame of their own (here the Entrance Hall 11466, an instance's town room) at their MMapper cell on the land, where nothing of that frame stands; every rock and bush of 11432's south side stood 'beside a town wall' and was dropped, the side held `wall` with nothing drawn (picture o411: open grass south). 27 land sides were shadowed by such phantom walls, 10 emptied (11432 south, 11426 north, 11427 west, 514 west, 258 west, 2587 north, 103416 east, 114937 north, 11845 west, 514 north). Fix (bake/side_pieces.py wall_lines()): a framed room's plate stands no wall on the land; tests/test_side_pieces.py test_a_framed_rooms_plate_stands_no_wall_on_the_land. 11432 west was 16% shadowed too.
Pictures before: ../storage/tmp/walls (arch)/before1, before2. NEEDS THE LANDING BAKE (sides); not seen after.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> South of 11432 has a wide gap between two ruined wall pieces filled only with knee-high stone stubs and bushes, reads as an opening; the west mixes ruined walls with a smooth grey block section.

Look at: 11432-side-south (centre-left gap), 11432-side-west

Pictures:
- <storage>/tmp/shots-ef78-b2/MAPEDIT.411/11432-play-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.411/11432-play-west.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.411/11432-side-south.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.411/11432-side-west.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.411/11432-overview.png
- <storage>/tmp/shots-ef78-b2/MAPEDIT.411/11432-close.png

## Why the ef78 bake did not show it, and the fix (fix/walls-2, 2026-11-22)

The phantom wall fix let the side's own ruined wall stand; its breaks closed with rubble 1.05-1.3 tall (knee to waist on a stones model). Fix: a ruin's break rubble stands 1.5-1.9 and closes over its crest only (WALL_RUBBLE, HEAP_CREST rubble). Not changed: the plain grey block stretches of a ruined wall (stand-in boxes where no ruin model is chosen) are another look question. Waits for the landing bake.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> South: the break between the two ruined wall pieces is still filled with pale stone posts and a bush with grass showing through; west still has the plain smooth grey block stretch beside the ruin.

Look at: 11432-side-south (centre-left), 11432-side-west

Pictures:
- <storage>/tmp/shots-4b17-b2/MAPEDIT.411/11432-play-south.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.411/11432-play-west.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.411/11432-side-south.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.411/11432-side-west.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.411/11432-overview.png
- <storage>/tmp/shots-4b17-b2/MAPEDIT.411/11432-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/walls-2 gone (2026-12-01); back to the open pool.

## Audit 2026-12-20

Moved misfiled `owner: FIX.375` (status `open`) to `covered_by` and reset `owner: "unassigned"` so worker pickup is not falsely blocked.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
