---
id: "MAPEDIT.727"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "66e1e38f95c5ff5291e2a255a6c9c989"
requested_at: "2026-11-14T16:00:50Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.727 — this floor looks silly, plain city paved load like squarish floor in the middle of the plain. I gues

## Request and captured context

```json
{
  "context": {
    "current_room": "5049",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5049"
  },
  "created_at": "2026-11-14T16:00:50Z",
  "description": "this floor looks silly, plain city paved load like squarish floor in the middle of the plain. I guess we need a special terrain type here - ruins, rubble and mostly in the south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "66e1e38f95c5ff5291e2a255a6c9c989",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -80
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
          265,
          -80,
          1.02836275100708
        ]
      },
      "key": "mume:7301378",
      "map_id": "5049",
      "mmapper_cell": [
        265,
        -80,
        0
      ],
      "name": "Before the Castle Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:00:55.539Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. three hand lines (broken masonry SW, rubble SE, small heap NE); no ruins terrain type; guard none Owed: a picture after the next bake (look: ruin:5049:orbit:0:0.6:24; if not enough, a terrain type is a new feature).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
