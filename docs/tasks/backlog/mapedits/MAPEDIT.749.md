---
id: "MAPEDIT.749"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "926d7212e3cf62546092dd35eafbde22"
requested_at: "2026-11-14T16:20:20Z"
closed: "2026-11-20"
---

# MAPEDIT.749 — exit east and may be south not blocked

## Request and captured context

```json
{
  "context": {
    "current_room": "5442",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5442"
  },
  "created_at": "2026-11-14T16:20:20Z",
  "description": "exit east and may be south not blocked",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "926d7212e3cf62546092dd35eafbde22",
  "rooms": [
    {
      "authored": {
        "centre": [
          291,
          -87
        ],
        "frame": "space:the-stoor-village",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-stoor-village",
        "position": [
          291,
          -87,
          0
        ]
      },
      "key": "mume:6446783",
      "map_id": "5442",
      "mmapper_cell": [
        291,
        -87,
        0
      ],
      "name": "A Small River"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:20:25.870Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): data/overlays/sides_hand.json line stoor-river-gorge (cliff): the closed sides of the Stoor village river rooms: 5444 south and west, 5445 west, north and east, 5441 north, 5442 east and south, 5443 north, west and south ("the mighty canyon walls", "a gorge sixty feet deep. The cliffs rise sheerly"). Shows after the bake. Undo: drop the line. Visual acceptance: pending.
