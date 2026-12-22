---
id: "MAPEDIT.294"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9ca3edc9b409a82335e626387f90c1b2"
requested_at: "2026-10-31T23:38:53Z"
closed: "2026-11-15"
---

# MAPEDIT.294 — the entrance to the north is totally unrecognizable. Its way too far east

## Request and captured context

```json
{
  "context": {
    "current_room": "2547",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2547"
  },
  "created_at": "2026-10-31T23:38:53Z",
  "description": "the entrance to the north is totally unrecognizable. Its way too far east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9ca3edc9b409a82335e626387f90c1b2",
  "rooms": [
    {
      "authored": {
        "centre": [
          176.0,
          -69.0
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
          176.0,
          -69.0,
          0.860224187374115
        ]
      },
      "key": "mume:4013152",
      "map_id": "2547",
      "mmapper_cell": [
        176,
        -69,
        0
      ],
      "name": "Grassy Field"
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

space:the-brockenbores Portal at (176,-68) size 2x1 (was x 176.5), on 2547's north side. Spec: tools/place_by_hand/hand_20261101_shire_east.json. Undo: drop its lines (and the hand-written entries named in the spec's notes in this batch) and bake again. Picture: storage/mapedit-batch/2026-11-01/C2/.

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
