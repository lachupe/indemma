---
id: "MAPEDIT.849"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ae12f2874db4f941c97d240637a60b33"
requested_at: "2026-11-16T00:01:47Z"
closed: "2026-11-18"
---

# MAPEDIT.849 — This house should not have walls, its a model

## Request and captured context

```json
{
  "context": {
    "current_room": "2777",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2777"
  },
  "created_at": "2026-11-16T00:01:47Z",
  "description": "This house should not have walls, its a model",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ae12f2874db4f941c97d240637a60b33",
  "rooms": [
    {
      "authored": {
        "centre": [
          187,
          -70
        ],
        "frame": "space:abandoned-hobbit-hole",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          185,
          -71,
          1.42008697986603
        ]
      },
      "key": "mume:8023805",
      "map_id": "2777",
      "mmapper_cell": [
        187,
        -70,
        0
      ],
      "name": "Abandoned Hobbit Hole"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T00:01:52.943Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 834 (map-edit coordinator, 2026-11-16/17)

Edit: tools/place_by_hand/hand_20261116_abandoned_hobbit_hole.json: space:abandoned-hobbit-hole an instance drawn as the model assets/town/meshy-shire/Hobbit_Small_Hole_A.glb (no walls), front 2775 east, against Bridgefields' east side. Undo: drop the spec's line.
Visual acceptance: not inspected. No preview bake (the user, 2026-11-17 02:40: no preview bakes, "I will test later"); the picture check comes after the landing. Branch mapedit/batch-834.
