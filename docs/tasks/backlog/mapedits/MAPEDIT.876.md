---
id: "MAPEDIT.876"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ff228eaaf6bdfccf3c8191c5d8d22138"
requested_at: "2026-11-16T21:09:00Z"
closed: "2026-11-18"
---

# MAPEDIT.876 — this room completelly lacks floor. Is totally transparent

## Request and captured context

```json
{
  "context": {
    "current_room": "8291",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8291"
  },
  "created_at": "2026-11-16T21:09:00Z",
  "description": "this room completelly lacks floor. Is totally transparent",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ff228eaaf6bdfccf3c8191c5d8d22138",
  "rooms": [
    {
      "authored": {
        "centre": [
          461,
          -56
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
          461,
          -56,
          13.4680709838867
        ]
      },
      "key": "mume:7217574",
      "map_id": "8291",
      "mmapper_cell": [
        461,
        -57,
        0
      ],
      "name": "Rocky Path"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:09:10.534Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): Cause (likely, not proven): the hut instance space:inside-the-hut claimed 8291's cell through its portal footprint (found.json lists (461,-56)); MAPEDIT.793's portal at (461.1875,-56.75) reached into that cell, which was laid level and drawn as a dark square. The portal is moved to y -56.84 (spec hand_20261116_hut_rocky_path.json). Fallback if the floor is still missing: portal size [0.625,0.5] at -56.77. Undo: drop the spec's line. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
