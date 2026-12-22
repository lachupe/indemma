---
id: "MAPEDIT.813"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ce98cd947586eeabc5de46aca9d716e7"
requested_at: "2026-11-15T00:51:33Z"
closed: "2026-11-17"
---

# MAPEDIT.813 — this does NOT have to be an instance and fits well into the world

## Request and captured context

```json
{
  "context": {
    "current_room": "11010",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11010"
  },
  "created_at": "2026-11-15T00:51:33Z",
  "description": "this does NOT have to be an instance and fits well into the world",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ce98cd947586eeabc5de46aca9d716e7",
  "rooms": [
    {
      "authored": {
        "centre": [
          221,
          -151
        ],
        "frame": "space:among-the-hedgerow",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:among-the-hedgerow",
        "position": [
          221,
          -151,
          0
        ]
      },
      "key": "mume:2596305",
      "map_id": "11010",
      "mmapper_cell": [
        221,
        -151,
        0
      ],
      "name": "Among the Hedgerow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:51:39.049Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The rules' instance space:among-the-hedgerow is turned down; the six hedgerow rooms stand in the world on their MMapper cells (no clash).
Batch: tools/place_by_hand/hand_20261115_hedgerow.json (spec hand-20261115-hedgerow); undo: drop the rejection. Visual acceptance: pending.
