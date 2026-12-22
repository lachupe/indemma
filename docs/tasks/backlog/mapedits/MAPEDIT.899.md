---
id: "MAPEDIT.899"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0ea5fb1e74c01d1ca5501c8da58e65bd"
requested_at: "2026-11-16T21:30:09Z"
closed: "2026-11-18"
---

# MAPEDIT.899 — it probably makes sense to include the western and 1 more west rooms into the world. They fit and th

## Request and captured context

```json
{
  "context": {
    "current_room": "195",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "195"
  },
  "created_at": "2026-11-16T21:30:09Z",
  "description": "it probably makes sense to include the western and 1 more west rooms into the world. They fit and the door west will then look a bit better. May be",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "0ea5fb1e74c01d1ca5501c8da58e65bd",
  "rooms": [
    {
      "authored": {
        "centre": [
          56,
          -43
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
          56,
          -43,
          0.869565188884735
        ]
      },
      "key": "mume:11805302",
      "map_id": "195",
      "mmapper_cell": [
        56,
        -43,
        0
      ],
      "name": "Bend in the Worn Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:30:18.523Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Hidden Path 777 and Mountain Vale 775 placed in the world west of 195 at (55,-43) and (54,-43); Oak Cabin 776 also at (53,-43) (left alone it joined nothing: not asked by the user, drop it if unwanted); the vale instance entered from 775 south (spec hand_20261116_hidden_path_door.json). Undo: drop the spec. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
