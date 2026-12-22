---
id: "MAPEDIT.178"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2c54c89129351c9aab252ebecd7b9ae4"
requested_at: "2026-10-31T11:51:50Z"
closed: "2026-11-27"
---

# MAPEDIT.178 — we need a proper model for something like tower entrances or tower. This models that we use right no

## Request and captured context

```json
{
  "context": {
    "current_room": "87",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "87"
  },
  "created_at": "2026-10-31T11:51:50Z",
  "description": "we need a proper model for something like tower entrances or tower. This models that we use right now are too thin, without any visible entrance - and there is one to the east in this room, it leads straight into the tower or rartehr this complex",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2c54c89129351c9aab252ebecd7b9ae4",
  "rooms": [
    {
      "authored": {
        "centre": [
          33.0,
          -45.25
        ],
        "frame": "",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          33.0,
          -45.0,
          11.0665760040283
        ]
      },
      "key": "mume:5213486",
      "map_id": "87",
      "mmapper_cell": [
        33,
        -45,
        0
      ],
      "name": "End of the Worn Trail"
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

## Batch 2026-10-31

Tower entrances with a visible door belong with FEAT.96 (remodel the entrance models).

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.96.
