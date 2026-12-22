---
id: "MAPEDIT.1013"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7b36b0b126e2a865ede59798632daf0f"
requested_at: "2026-11-18T23:30:36Z"
closed: "2026-11-28"
---

# MAPEDIT.1013 — actually this one room may be outside of the instance and placed on a map

## Request and captured context

```json
{
  "context": {
    "current_room": "9188",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9188"
  },
  "created_at": "2026-11-18T23:30:36Z",
  "description": "actually this one room may be outside of the instance and placed on a map",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7b36b0b126e2a865ede59798632daf0f",
  "rooms": [
    {
      "authored": {
        "centre": [
          477,
          -55
        ],
        "frame": "space:a-flooded-escape-tunnel",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-flooded-escape-tunnel",
        "position": [
          477,
          -55,
          0
        ]
      },
      "key": "mume:13285196",
      "map_id": "9188",
      "mmapper_cell": [
        477,
        -55,
        0
      ],
      "name": "Ruined Cottage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:30:42.497Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Ruined Cottage 9188 leaves the outpost's instance and stands in the world at its map cell (477,-55), north of the Cottage in the Plains 9117 (whose way north now meets it); its way down to the escape tunnel is a side way of the instance with no model. Spec tools/place_by_hand/hand_20261119_anduin_vales.json. Undo: drop the 9188 line and the space's rooms list and `map:9188 down` portal, apply again. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> It is good, but might be better to use some of the ruined walls, higher ones

Capture rooms: 9188, 1013
