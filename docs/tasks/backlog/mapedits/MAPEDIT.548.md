---
id: "MAPEDIT.548"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0f3cd8b0f01b43dace48d0b0c9cca665"
requested_at: "2026-11-09T23:02:44Z"
implementers: ["9741848e-2cff-44ae-bb0b-c97932812bea", "mapedit-548"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.548 — this is a ford, dried up ford, not full blown river as it is rendered

## Request and captured context

```json
{
  "context": {
    "current_room": "119632",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119632"
  },
  "created_at": "2026-11-09T23:02:44Z",
  "description": "this is a ford, dried up ford, not full blown river as it is rendered",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0f3cd8b0f01b43dace48d0b0c9cca665",
  "rooms": [
    {
      "authored": {
        "centre": [
          330.0,
          -170.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          330.0,
          -170.0,
          1.1175217628479
        ]
      },
      "key": "mume:9480270",
      "map_id": "119632",
      "mmapper_cell": [
        330,
        -170,
        0
      ],
      "name": "Dried-up Ford on the Stream"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Fable review note, 2026-11-11

Needs a readings_water row (dry ford), then the bake (FIX.444); the wrong layer for a hand edit. Source: storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md finding 9.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): not done on main: on the last bake Dried-up Ford on the Stream 119632 is wet over 50 of its 64 points, 0.7 deep, the same as the stream's other SHALLOW rooms (13145, 13156). The cause is a rule: a SHALLOW room's channel has one width and depth (bake/planes_faces.py CHANNEL) whatever its words say ("dried-up", "a trickle"), and readings_water.json carries only pace and waterfalls; FIX.444 part 2 (water rows: ford/dry) is the place. Left open with FIX.444.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1347 (Rooms whose words say dry land or a dry bed are still laid as water, and a bridge gets no bank there), and this ticket waits for it.

One part belongs to FIX.798; see its note of 2026-12-21.

## Session 2026-12-23

Met by FIX.1347, already in base 112ba7227f: readings_water.json gives 119632 water_dry ground bed from the room's own words; test_dry_ground 16 OK. The laptop bake of 12-23 12:31 lacks it, so it shows only after a later bake; look then (dry-ford:119632:orbit:180:0.8:30, eyes 0 and 180). No code change, no commit. South neighbour 13118 A Hedgerow (SHALLOW, 'old tributary', tracks in the dirt) is still laid as water: not named by the user, left as is.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
