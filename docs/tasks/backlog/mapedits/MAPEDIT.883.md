---
id: "MAPEDIT.883"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a6163ccac3929be323c2f726852df945"
requested_at: "2026-11-16T21:13:40Z"
closed: "2026-11-18"
---

# MAPEDIT.883 — in this room the trees also do not fade away

## Request and captured context

```json
{
  "context": {
    "current_room": "2735",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "2735"
  },
  "created_at": "2026-11-16T21:13:40Z",
  "description": "in this room the trees also do not fade away",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a6163ccac3929be323c2f726852df945",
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
        "storey": 2
      },
      "display": {
        "frame": "",
        "position": [
          189,
          -69,
          3.70173907279968
        ]
      },
      "key": "fp:473aa8c8e83e",
      "map_id": "2735",
      "mmapper_cell": [
        197,
        -70,
        0
      ],
      "name": "On a Huge Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:13:45.699Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
