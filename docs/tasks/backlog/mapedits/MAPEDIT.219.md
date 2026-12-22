---
id: "MAPEDIT.219"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "73d91328c427ebcba9924c173c911a04"
requested_at: "2026-10-31T13:58:10Z"
closed: "2026-11-01"
---

# MAPEDIT.219 — probably raise this room and the southern one

## Request and captured context

```json
{
  "context": {
    "current_room": "982",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "982"
  },
  "created_at": "2026-10-31T13:58:10Z",
  "description": "probably raise this room and the southern one",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "73d91328c427ebcba9924c173c911a04",
  "rooms": [
    {
      "authored": {
        "centre": [
          71.0,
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
          71.0,
          -65.0,
          0.440726906061172
        ]
      },
      "key": "mume:1829126",
      "map_id": "982",
      "mmapper_cell": [
        71,
        -65,
        0
      ],
      "name": "Loft"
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

## Superseded (2026-10-31 batch review)

replaced by the user's later word on the same room, MAPEDIT.221 ("ok, i changed my mind").
