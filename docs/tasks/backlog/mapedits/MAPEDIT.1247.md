---
id: "MAPEDIT.1247"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "53189fc27ccc69f35d584f823f27453c"
requested_at: "2026-11-26T22:19:28Z"
covered_by: "FIX.793"
landed: "97fcf0ea9d09 2026-12-18"
implementers: ["82929b12-100e-4e02-9245-3397f8192e02", "mapedit-1247"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1247 — no walls in this room and also wall to the north with an opening and no door. I ALSO can see some st

## Request and captured context

```json
{
  "context": {
    "current_room": "6169",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6169"
  },
  "created_at": "2026-11-26T22:19:28Z",
  "description": "no walls in this room and also wall to the north with an opening and no door. I ALSO can see some stranger room like things to the north, which look like rooms UP and north",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "53189fc27ccc69f35d584f823f27453c",
  "rooms": [
    {
      "authored": {
        "centre": [
          345,
          -85
        ],
        "frame": "space:a-musty-old-room",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          345,
          -85,
          0.93410325050354
        ]
      },
      "key": "fp:6938d4614104",
      "map_id": "6169",
      "mmapper_cell": [
        345,
        -86,
        0
      ],
      "name": "A Storage Cellar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T22:19:40.227Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> unchanged: only a north wall with a doorless gap; west, east and south are open to grass and dark ground (6169-close.png, 6169-up.png); the strange flat grey slab with a wall row still stands to the north (6169-play-north.png, 6169-overview.png)

Look at: room 6169: walls W/E/S, a door in the north gap, and the grey room-like slab north of it

Pictures:
- <storage>/tmp/shots-s1128f/MAPEDIT.1247/6169-play-north.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1247/6169-side-north.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1247/6169-up.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1247/6169-overview.png
- <storage>/tmp/shots-s1128f/MAPEDIT.1247/6169-close.png

## Verification 2026-11-28: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 6169 A Storage Cellar: W/E/S walls now stand, but the north wall keeps a doorway gap with no door looking out over a grey plate to the outdoor town wall and gate.

Look at: 6169-eyes0.png centre gap; 6169-play.png north side

Pictures:
- <storage>/ticket-shots/s1128g-hand/6169-eyes0.png (on arch; laptop iGPU, main 87ffdbec9)
- <storage>/ticket-shots/s1128g-hand/6169-eyes180.png
- <storage>/ticket-shots/s1128g-hand/6169-play.png

## Triage 2026-11-30

Verdict c (failed verification, still open): Verified 2026-11-28 failed twice (b5a8b8831): 6169 W/E/S walls now stand but the north wall keeps a doorless gap and a grey plate over the outdoor town wall and gate. Owner: cities (town walls). Table: docs/tasks/triage-stale-1130.md.

## Acceptance 2026-12-01: broken

The user's words (tools/accept.py, 2026-12-01-2351.json):

> Still broken. Assign fable to see what the fuck is happening here

## Root cause (2026-12-02)

Covered by FIX.793 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> no on clauses 2 and 3 (third failure): 6169-close/-play-north show plank walls on west, north and east and none on the south edge; the north wall is now solid planks with a ladder in the NE corner, no opening at all; and 6169-play-north/-up/-overview still show large dark rectangular plates north and west of the room reaching to the fence, the 'stranger room like things to the north'.

Look at: 6169 from inside at eye height toward south

Pictures:
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1247/6169-play-north.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1247/6169-side-north.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1247/6169-up.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1247/6169-overview.png
- <storage>/ticket-shots/2026-12-18-164613/MAPEDIT.1247/6169-close.png

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.793 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Walls: already met by FIX.957 (f14cde95f6). Today's baked data: 6169 west, north, east, south each 8 timber kit pieces at the cellar floor (z -0.32), no doorway on north (data; no picture taken). Rooms up/north: not proven; the dark plates seen 12-19 need a picture on the current bake (guess: the house's own ground cells 6164-6167 with no floor drawn from below). No change, no commit; branch claude/mapedit-1247-13b1d7 @ 240a21927b. Views: 6169 eyes 0/90/180/270, orbit:0:0.8:20.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
