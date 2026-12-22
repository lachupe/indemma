---
id: "MAPEDIT.884"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d6ff03da70e6ff4df915c7cfa4757440"
requested_at: "2026-11-16T21:13:44Z"
closed: "2026-11-18"
---

# MAPEDIT.884 — in this room the trees also do not fade away

## Request and captured context

```json
{
  "context": {
    "current_room": "2733",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2733"
  },
  "created_at": "2026-11-16T21:13:44Z",
  "description": "in this room the trees also do not fade away",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d6ff03da70e6ff4df915c7cfa4757440",
  "rooms": [
    {
      "authored": {
        "centre": [
          188.75,
          -69
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          189,
          -69,
          1.7017662525177
        ]
      },
      "key": "fp:e842539a5ca4",
      "map_id": "2733",
      "mmapper_cell": [
        196,
        -69,
        0
      ],
      "name": "A Beautiful Valley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:13:45.741Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
