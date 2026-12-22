---
id: "MAPEDIT.141"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
legacy_id: "MAPEDIT.141"
owner: "unassigned"
request_id: "2ad2ada7b2edc24b404af86918c0e9c8"
requested_at: "2026-10-26T16:25:30Z"
closed: "2026-11-15"
---

# MAPEDIT.141 — this room literally states, this is foothills of a mountain caradhras, but we have no mountain. I th

## Request and captured context

```json
{
  "context": {
    "current_room": "15242",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15242"
  },
  "created_at": "2026-10-26T16:25:30Z",
  "description": "this room literally states, this is foothills of a mountain caradhras, but we have no mountain. I think the amount of reddish rooms here should likely be reduced a bit and only what we count as caradharas should be red. And cararhras should be exactly to the east from here and also border the redhorn pass. This is the mountain the pass goes around",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "/home/db/mume/mume3d-store/maps/adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2ad2ada7b2edc24b404af86918c0e9c8",
  "rooms": [
    {
      "authored": {
        "centre": [
          374.0,
          -147.0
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
          374.0,
          -147.0,
          23.7296199798584
        ]
      },
      "key": "mume:8537772",
      "map_id": "15242",
      "mmapper_cell": [
        374,
        -147,
        0
      ],
      "name": "Foothills of Caradhras"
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

Triage 2026-11-07 (map-edit coordinator): done earlier (batch Outcome above); waits for the user's look.
