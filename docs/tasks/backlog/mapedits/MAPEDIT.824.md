---
id: "MAPEDIT.824"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9d737e6cbfc0a3a00a64cdefe48b1623"
requested_at: "2026-11-15T01:01:36Z"
closed: "2026-11-15"
---

# MAPEDIT.824 — wall east missing

## Request and captured context

```json
{
  "context": {
    "current_room": "11547",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11547"
  },
  "created_at": "2026-11-15T01:01:36Z",
  "description": "wall east missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9d737e6cbfc0a3a00a64cdefe48b1623",
  "rooms": [
    {
      "authored": {
        "centre": [
          209,
          -189
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          209,
          -189,
          0
        ]
      },
      "key": "mume:12464393",
      "map_id": "11547",
      "mmapper_cell": [
        208,
        -189,
        0
      ],
      "name": "West Alley"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:01:41.277Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
