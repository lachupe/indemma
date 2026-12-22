---
id: "MAPEDIT.1054"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d5a2d0e4cc5c651b8427adeb9d127f84"
requested_at: "2026-11-19T00:23:03Z"
closed: "2026-11-20"
---

# MAPEDIT.1054 — this exact room may probably be instead NOT be an instance and be squeezed into its parent room to t

## Request and captured context

```json
{
  "context": {
    "current_room": "106126",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106126"
  },
  "created_at": "2026-11-19T00:23:03Z",
  "description": "this exact room may probably be instead NOT be an instance and be squeezed into its parent room to the north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d5a2d0e4cc5c651b8427adeb9d127f84",
  "rooms": [
    {
      "authored": {
        "centre": [
          526,
          -86
        ],
        "frame": "space:decomposed-cottage",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:decomposed-cottage",
        "position": [
          526,
          -86,
          0
        ]
      },
      "key": "mume:8321087",
      "map_id": "106126",
      "mmapper_cell": [
        526,
        -86,
        0
      ],
      "name": "Decomposed Cottage within Dense Vegetation"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:23:08.654Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The Decomposed Cottage's one-room instance (MAPEDIT.63 item 2) is turned down. Decomposed Cottage within Dense Vegetation 106126 is squeezed into the south half of its parent room's cell, Mirkwood Forest 106127 (527,-83), which keeps the north half; the cottage meets Deep in the Mirkwood Tangle 106094 east, its hidden door. Spec tools/place_by_hand/hand_20261119_mirkwood_east.json (--force over MAPEDIT.63's space entry). Undo: drop the decomposed-cottage line and the two MAPEDIT.1054 room lines. Visual acceptance: pending.
