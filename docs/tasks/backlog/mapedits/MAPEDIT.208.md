---
id: "MAPEDIT.208"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ef06e540dcd56be84c353d3a38af5c90"
requested_at: "2026-10-31T12:57:18Z"
closed: "2026-11-01"
---

# MAPEDIT.208 — Make this an instance with the outpost sign AND with the look over the valley below. i.e. place the 

## Request and captured context

```json
{
  "context": {
    "current_room": "111021",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111021"
  },
  "created_at": "2026-10-31T12:57:18Z",
  "description": "Make this an instance with the outpost sign AND with the look over the valley below. i.e. place the room W W N U to overlook the valley",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ef06e540dcd56be84c353d3a38af5c90",
  "rooms": [
    {
      "authored": {
        "centre": [
          56.0,
          -56.0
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
          56.0,
          -56.0,
          0.59442937374115
        ]
      },
      "key": "fp:6b4c23e55a02",
      "map_id": "111021",
      "mmapper_cell": [
        56,
        -56,
        0
      ],
      "name": "Ridge Overlooking the River"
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

a duplicate of MAPEDIT.207 (the same words filed twice, 4 s apart).
