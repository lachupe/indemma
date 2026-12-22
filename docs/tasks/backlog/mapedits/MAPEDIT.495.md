---
id: "MAPEDIT.495"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "72ee436091609c21407a799598509189"
requested_at: "2026-11-07T17:31:21Z"
closed: "2026-11-20"
---

# MAPEDIT.495 — put this room 1s of grocery, its northern room

## Request and captured context

```json
{
  "context": {
    "current_room": "11578",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11578"
  },
  "created_at": "2026-11-07T17:31:21Z",
  "description": "put this room 1s of grocery, its northern room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "72ee436091609c21407a799598509189",
  "rooms": [
    {
      "authored": {
        "centre": [
          214.0,
          -190.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          214.0,
          -190.0,
          -1.0
        ]
      },
      "key": "mume:7308041",
      "map_id": "11578",
      "mmapper_cell": [
        219,
        -198,
        0
      ],
      "name": "Chapman's Lane"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: Chapman's Lane 11578 stands at 214,-190, straight south of The Grocery 11537 (214,-189) (tools/place_by_hand/tharbad.json, MAPEDIT.495 line). Undo: drop that line. Visual acceptance: pending.
