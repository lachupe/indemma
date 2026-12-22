---
id: "MAPEDIT.820"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "55b0823759c115dbb52051163207e999"
requested_at: "2026-11-15T01:00:08Z"
closed: "2026-11-15"
---

# MAPEDIT.820 — where is the exit east? I mean why is there no wall???

## Request and captured context

```json
{
  "context": {
    "current_room": "11535",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11535"
  },
  "created_at": "2026-11-15T01:00:08Z",
  "description": "where is the exit east? I mean why is there no wall???",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "55b0823759c115dbb52051163207e999",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -190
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
          213,
          -190,
          0
        ]
      },
      "key": "mume:4856668",
      "map_id": "11535",
      "mmapper_cell": [
        213,
        -190,
        0
      ],
      "name": "Main Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:00:14.090Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
