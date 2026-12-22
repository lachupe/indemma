---
id: "MAPEDIT.889"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7fe70ec90824a062da8a74d8e9030737"
requested_at: "2026-11-16T21:17:04Z"
closed: "2026-11-18"
---

# MAPEDIT.889 — this room is a model and a room at the same time. Has all the walls, probably should be an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "3131",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3131"
  },
  "created_at": "2026-11-16T21:17:04Z",
  "description": "this room is a model and a room at the same time. Has all the walls, probably should be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7fe70ec90824a062da8a74d8e9030737",
  "rooms": [
    {
      "authored": {
        "centre": [
          190,
          -79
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
          190,
          -79,
          0.744735062122345
        ]
      },
      "key": "fp:45ffc75cf49c",
      "map_id": "3131",
      "mmapper_cell": [
        190,
        -79,
        0
      ],
      "name": "Mayor of Newbury's Office"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:17:10.248Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Mayor of Newbury's Office 3131 made an instance of its one room, entered from Newbury 3130 north, house icon (spec hand_20261116_newbury_office.json). The see-through model SE of it was not identified. Undo: drop the space. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
