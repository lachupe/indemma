---
id: "MAPEDIT.304"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f76aa6907c536ca1e230cb508470b416"
requested_at: "2026-10-31T23:47:43Z"
closed: "2026-11-15"
---

# MAPEDIT.304 — make this complex an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "3144",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3144"
  },
  "created_at": "2026-10-31T23:47:43Z",
  "description": "make this complex an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f76aa6907c536ca1e230cb508470b416",
  "rooms": [
    {
      "authored": {
        "centre": [
          181.0,
          -96.0
        ],
        "frame": "space:maggot-s-farm",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          180.0,
          -85.0,
          0.583389937877655
        ]
      },
      "key": "mume:10489673",
      "map_id": "3144",
      "mmapper_cell": [
        181,
        -96,
        0
      ],
      "name": "Maggot's Farm"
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

space:maggot-s-farm is an instance now (hand entry display instance); space:living-room-5 stays nested in it (parent space:maggot-s-farm). Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
