---
id: "MAPEDIT.1043"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "40e8eedae5dc3ec3d008e4f8355c4020"
requested_at: "2026-11-19T00:07:33Z"
closed: "2026-11-20"
---

# MAPEDIT.1043 — an instance this and western rooms, place between rooms

## Request and captured context

```json
{
  "context": {
    "current_room": "104743",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104743"
  },
  "created_at": "2026-11-19T00:07:33Z",
  "description": "an instance this and western rooms, place between rooms",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "40e8eedae5dc3ec3d008e4f8355c4020",
  "rooms": [
    {
      "authored": {
        "centre": [
          505,
          -78
        ],
        "frame": "space:well-kept-barn",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          504,
          -79,
          2.20667386054993
        ]
      },
      "key": "mume:5291505",
      "map_id": "104743",
      "mmapper_cell": [
        505,
        -78,
        -1
      ],
      "name": "Wooden Farmhouse"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:07:38.968Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: the Wooden Farmhouse 104743 and the Well-kept Barn 104742 an instance, not a miniature, drawn on the border between Farmed Fields 104711 and Bend in the Dusty Path 104714. Undo: drop the line. Visual acceptance: pending.
