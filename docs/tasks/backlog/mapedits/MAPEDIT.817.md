---
id: "MAPEDIT.817"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "59edcf3a16e8915f92d22fd9c2b30b90"
requested_at: "2026-11-15T00:58:49Z"
closed: "2026-11-15"
---

# MAPEDIT.817 — Where is northern wall???

## Request and captured context

```json
{
  "context": {
    "current_room": "11507",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11507"
  },
  "created_at": "2026-11-15T00:58:49Z",
  "description": "Where is northern wall???",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "59edcf3a16e8915f92d22fd9c2b30b90",
  "rooms": [
    {
      "authored": {
        "centre": [
          212,
          -197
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
          212,
          -197,
          0
        ]
      },
      "key": "mume:12427992",
      "map_id": "11507",
      "mmapper_cell": [
        212,
        -198,
        0
      ],
      "name": "Inside the South Gate of Tharbad"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:58:54.676Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
