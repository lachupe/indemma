---
id: "MAPEDIT.251"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cc125dc45d9083db008d5b6ba0c2790b"
requested_at: "2026-10-31T22:59:38Z"
closed: "2026-12-12"
---

# MAPEDIT.251 — same in thos room - portal in the wall leads north

## Request and captured context

```json
{
  "context": {
    "current_room": "112620",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112620"
  },
  "created_at": "2026-10-31T22:59:38Z",
  "description": "same in thos room - portal in the wall leads north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cc125dc45d9083db008d5b6ba0c2790b",
  "rooms": [
    {
      "authored": {
        "centre": [
          65.0,
          -100.0
        ],
        "frame": "space:corridor-by-massive-metal-doors",
        "size": [
          1.0,
          1.0
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:corridor-by-massive-metal-doors",
        "position": [
          65.0,
          -100.0,
          -2.0
        ]
      },
      "key": "mume:5788380",
      "map_id": "112620",
      "mmapper_cell": [
        66,
        -101,
        0
      ],
      "name": "Stone-walled Hall at the Base of a Staircase"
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

Not geometry: routed to FEAT.168 (a portal drawn in a wall). See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.168.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
