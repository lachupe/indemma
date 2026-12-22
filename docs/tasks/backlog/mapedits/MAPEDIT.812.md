---
id: "MAPEDIT.812"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8c782e7b19cc3371f9f2b8b675bf9c84"
requested_at: "2026-11-15T00:49:00Z"
closed: "2026-11-17"
---

# MAPEDIT.812 — undo the miniature make this and souther room part of the instance to the east

## Request and captured context

```json
{
  "context": {
    "current_room": "120950",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120950"
  },
  "created_at": "2026-11-15T00:49:00Z",
  "description": "undo the miniature make this and souther room part of the instance to the east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8c782e7b19cc3371f9f2b8b675bf9c84",
  "rooms": [
    {
      "authored": {
        "centre": [
          200,
          -120
        ],
        "frame": "space:cosy-farmhouse-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:cosy-farmhouse",
        "position": [
          200,
          -119,
          0
        ]
      },
      "key": "mume:16141522",
      "map_id": "120950",
      "mmapper_cell": [
        200,
        -120,
        0
      ],
      "name": "Cosy Farmhouse"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:49:09.356Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The rules' miniature space:cosy-farmhouse-2 is turned down; Cosy Farmhouse 120950 and the Farmhouse Kitchen 120951 are rooms of the instance east of them.
Batch: tools/place_by_hand/hand_20261115_cosy_farmhouse.json (spec hand-20261115-cosy-farmhouse); undo: drop the rejection. Visual acceptance: pending.
