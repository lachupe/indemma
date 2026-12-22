---
id: "MAPEDIT.848"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea8bfed0f79a329388d7666616695202"
requested_at: "2026-11-15T20:32:42Z"
closed: "2026-11-18"
---

# MAPEDIT.848 — this room should actually be one storey up, its "on the tree" type

## Request and captured context

```json
{
  "context": {
    "current_room": "17171",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17171"
  },
  "created_at": "2026-11-15T20:32:42Z",
  "description": "this room should actually be one storey up, its \"on the tree\" type",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ea8bfed0f79a329388d7666616695202",
  "rooms": [
    {
      "authored": {
        "centre": [
          437,
          -166
        ],
        "frame": "space:path-in-the-mallorn-forest",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          438,
          -166,
          2.68172550201416
        ]
      },
      "key": "mume:1443634",
      "map_id": "17171",
      "mmapper_cell": [
        437,
        -166,
        1
      ],
      "name": "On a Flet"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T20:32:47.828Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 834 (map-edit coordinator, 2026-11-16/17)

Edit: tools/place_by_hand/hand_20261116_flet.json: On a Flet 17171 at (438,-166) storey 1 in space:path-in-the-mallorn-forest, straight over Path in the Mallorn Forest 16600 (as the Caras Galadhon flets). Fallback if the picture is wrong: a height statement (17171 above 16600 by a storey) in data/overlays/heights_hand.json.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.
