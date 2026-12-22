---
id: "MAPEDIT.298"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f1577a6f3d091a0d2463eb851f8ad3d5"
requested_at: "2026-10-31T23:42:17Z"
closed: "2026-11-15"
---

# MAPEDIT.298 — it seems the dwaling small city should be an instance, unless it fits its rooms perfectly after the 

## Request and captured context

```json
{
  "context": {
    "current_room": "103416",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103416"
  },
  "created_at": "2026-10-31T23:42:17Z",
  "description": "it seems the dwaling small city should be an instance, unless it fits its rooms perfectly after the legendhomes were removed",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f1577a6f3d091a0d2463eb851f8ad3d5",
  "rooms": [
    {
      "authored": {
        "centre": [
          185.0,
          -65.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          185.0,
          -65.0,
          1.34383487701416
        ]
      },
      "key": "mume:4502482",
      "map_id": "103416",
      "mmapper_cell": [
        185,
        -65,
        0
      ],
      "name": "Path to Dwaling"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-11-01

Dwaling fits: space:a-landing rejected, its 14 rooms stand at their MMapper cells in the world, no new clashes (geo verify clashes 19 vs 20 before). No instance needed. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
