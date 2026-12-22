---
id: "MAPEDIT.311"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6296c587d3cc9876f04f8f3f3c75f66f"
requested_at: "2026-10-31T23:52:47Z"
closed: "2026-11-15"
---

# MAPEDIT.311 — from here it is for sure an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "17481",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17481"
  },
  "created_at": "2026-10-31T23:52:47Z",
  "description": "from here it is for sure an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6296c587d3cc9876f04f8f3f3c75f66f",
  "rooms": [
    {
      "authored": {
        "centre": [
          184.0,
          -128.0
        ],
        "frame": "space:the-catacombs",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-old-forest",
        "position": [
          188.0,
          -128.0,
          1.0
        ]
      },
      "key": "mume:13944717",
      "map_id": "17481",
      "mmapper_cell": [
        186,
        -128,
        0
      ],
      "name": "The Sacrifice Hall"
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

space:the-catacombs (37 rooms, the Sacrifice Hall among them) is an instance (hand entry display instance) while the Old Forest round it is in the world. Reading: 'from here' = the whole Catacombs space. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
