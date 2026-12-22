---
id: "MAPEDIT.1069"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "02df485e7e36abf901aad3a31c42ba93"
requested_at: "2026-11-19T01:02:42Z"
closed: "2026-11-20"
---

# MAPEDIT.1069 — place it directly above lower room

## Request and captured context

```json
{
  "context": {
    "current_room": "107264",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107264"
  },
  "created_at": "2026-11-19T01:02:42Z",
  "description": "place it directly above lower room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "02df485e7e36abf901aad3a31c42ba93",
  "rooms": [
    {
      "authored": {
        "centre": [
          569,
          -73
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          569,
          -73,
          2.12805700302124
        ]
      },
      "key": "fp:e16297047091",
      "map_id": "107264",
      "mmapper_cell": [
        569,
        -73,
        0
      ],
      "name": "Tree-top Vantage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:02:47.503Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Tree-top Vantage 107264 is placed a storey over Inside an Oak 107263, its way down (569,-78, storey 1; it stood five cells north). The rule's house space:inside-an-oak (not laid out: both rooms stood in the world) is turned down so the vantage's line holds in the world. Spec hand_20261119_mirkwood_east.json. Undo: drop the 107264 line and the inside-an-oak line. Visual acceptance: pending.
