---
id: "MAPEDIT.911"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "dabbf0ac3e654ab343f79a9ac9782453"
requested_at: "2026-11-17T14:01:13Z"
---

# MAPEDIT.911 — west of here the city wall goes through the buildings

## Request and captured context

```json
{
  "context": {
    "current_room": "3851",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3851"
  },
  "created_at": "2026-11-17T14:01:13Z",
  "description": "west of here the city wall goes through the buildings",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "dabbf0ac3e654ab343f79a9ac9782453",
  "rooms": [
    {
      "authored": {
        "centre": [
          215,
          -12
        ],
        "frame": "space:fornost-erain",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          215,
          -12,
          0
        ]
      },
      "key": "mume:5623456",
      "map_id": "3851",
      "mmapper_cell": [
        215,
        -12,
        0
      ],
      "name": "Ruined Park under the High Cliff"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:01:19.412Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
