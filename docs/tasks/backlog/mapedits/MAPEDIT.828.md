---
id: "MAPEDIT.828"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dc4702ee35a37f3ac9c8a2b15fe85a2d"
requested_at: "2026-11-15T01:03:41Z"
closed: "2026-11-15"
---

# MAPEDIT.828 — also walls N and S missing

## Request and captured context

```json
{
  "context": {
    "current_room": "11575",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11575"
  },
  "created_at": "2026-11-15T01:03:41Z",
  "description": "also walls N and S missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dc4702ee35a37f3ac9c8a2b15fe85a2d",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -191
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          216,
          -191,
          -1
        ]
      },
      "key": "mume:6048774",
      "map_id": "11575",
      "mmapper_cell": [
        221,
        -199,
        0
      ],
      "name": "Chapman's Lane"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:03:59.388Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
