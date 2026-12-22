---
id: "MAPEDIT.803"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "865b6aef34b09bec4d1523d4b90ff396"
requested_at: "2026-11-15T00:30:57Z"
closed: "2026-11-20"
---

# MAPEDIT.803 — east looks like an approachable exit. add more rocks

## Request and captured context

```json
{
  "context": {
    "current_room": "2162",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2162"
  },
  "created_at": "2026-11-15T00:30:57Z",
  "description": "east looks like an approachable exit. add more rocks",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "865b6aef34b09bec4d1523d4b90ff396",
  "rooms": [
    {
      "authored": {
        "centre": [
          129,
          -88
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
          129,
          -88,
          2.66644024848938
        ]
      },
      "key": "mume:4130566",
      "map_id": "2162",
      "mmapper_cell": [
        129,
        -88,
        0
      ],
      "name": "The King Hill"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:31:02.993Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): a hand side line `mapedit1119-king-hill-east-rock` (kind rock) in data/overlays/sides_hand.json on The King Hill 2162's east side (no way there; "its sides are covered in a skin of chalk, an immovable face"). Shows after a bake. Undo: delete the line. Visual acceptance: pending.
