---
id: "MAPEDIT.952"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9b69d74209e80d54b57897caed8ed047"
requested_at: "2026-11-17T21:12:27Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.952 — problem with this room and similar is not the entrance, but the fact, that it looks like i can go pa

## Request and captured context

```json
{
  "context": {
    "current_room": "112982",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112982"
  },
  "created_at": "2026-11-17T21:12:27Z",
  "description": "problem with this room and similar is not the entrance, but the fact, that it looks like i can go past tne cave further north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9b69d74209e80d54b57897caed8ed047",
  "rooms": [
    {
      "authored": {
        "centre": [
          84,
          -73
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
          84,
          -73,
          2.01596474647522
        ]
      },
      "key": "mume:9669261",
      "map_id": "112982",
      "mmapper_cell": [
        84,
        -73,
        0
      ],
      "name": "Low Ridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T21:12:32.324Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o952): a cave entrance on a hillside; the way past it north is relief and cave design, not a wall. Not fixed here. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Map-edit package 2026-12-21

One part belongs to FIX.375; see its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. HS.1066: 112988 10.83 vs 112982 7.54 (higher ridge behind, met); 112982:north has 0 pieces, held "mouth". FIX.375 is in this bake Owed: a picture after the next bake (look: cave:112982:orbit:0:0.4:40 and 112982:side:north).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
