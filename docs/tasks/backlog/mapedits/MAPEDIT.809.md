---
id: "MAPEDIT.809"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b571d97314166be7bb9107c5412d7c1c"
requested_at: "2026-11-15T00:40:26Z"
closed: "2026-11-18"
---

# MAPEDIT.809 — place this room closer to its room below. I mean, real close.

## Request and captured context

```json
{
  "context": {
    "current_room": "110062",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110062"
  },
  "created_at": "2026-11-15T00:40:26Z",
  "description": "place this room closer to its room below. I mean, real close.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b571d97314166be7bb9107c5412d7c1c",
  "rooms": [
    {
      "authored": {
        "centre": [
          186,
          -130
        ],
        "frame": "space:the-catacombs",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-catacombs",
        "position": [
          186,
          -130,
          0
        ]
      },
      "key": "fp:b3df300201d9",
      "map_id": "110062",
      "mmapper_cell": [
        186,
        -130,
        0
      ],
      "name": "The Hatch in the Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:40:39.001Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Hatch in the Tunnel 110062 stands in the half cell over The Tunnel 110064 (184,-131.75, storey 1) and In the Well 110063 north of it, instead of two cells away.
Batch: tools/place_by_hand/hand_20261115_catacombs_hatch.json (spec hand-20261115-catacombs-hatch); undo: drop the two lines. Visual acceptance: pending.
