---
id: "MAPEDIT.983"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cefe122d3550591a464fed1035be5fb5"
requested_at: "2026-11-18T21:31:14Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.983 — in this room the trail texture got on the sides of the room. it is narrow

## Request and captured context

```json
{
  "context": {
    "current_room": "116968",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116968"
  },
  "created_at": "2026-11-18T21:31:14Z",
  "description": "in this room the trail texture got on the sides of the room. it is narrow",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cefe122d3550591a464fed1035be5fb5",
  "rooms": [
    {
      "authored": {
        "centre": [
          357,
          -141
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
          357,
          -141,
          9.26630401611328
        ]
      },
      "key": "mume:12396195",
      "map_id": "116968",
      "mmapper_cell": [
        357,
        -141,
        0
      ],
      "name": "Narrow Mountain Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:31:19.286Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1373 (Road paint climbs the walls of a narrow pass), and this ticket waits for it.

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit 8e97f4194e (FIX.1373), no way painted on the walls beside it. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
