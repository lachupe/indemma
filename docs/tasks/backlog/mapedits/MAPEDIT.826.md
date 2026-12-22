---
id: "MAPEDIT.826"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e730483a3d968e18d7d5e86d30174c15"
requested_at: "2026-11-15T01:02:07Z"
closed: "2026-11-15"
---

# MAPEDIT.826 — wall south missing

## Request and captured context

```json
{
  "context": {
    "current_room": "11545",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11545"
  },
  "created_at": "2026-11-15T01:02:07Z",
  "description": "wall south missing",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e730483a3d968e18d7d5e86d30174c15",
  "rooms": [
    {
      "authored": {
        "centre": [
          211,
          -188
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
          211,
          -188,
          0
        ]
      },
      "key": "mume:11424899",
      "map_id": "11545",
      "mmapper_cell": [
        209,
        -188,
        0
      ],
      "name": "The Old Tower Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:02:13.024Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker note (batch mapedit-1115, 2026-11-15): Skipped: wall class (another worker has wall, open-side and door tickets).
