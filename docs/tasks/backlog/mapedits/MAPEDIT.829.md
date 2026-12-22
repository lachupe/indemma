---
id: "MAPEDIT.829"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "63e4936104e228bfafb20aee523547f3"
requested_at: "2026-11-15T01:04:25Z"
closed: "2026-11-27"
---

# MAPEDIT.829 — there is NO exit leading east. Walls are completelly broken

## Request and captured context

```json
{
  "context": {
    "current_room": "93651",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "93651"
  },
  "created_at": "2026-11-15T01:04:25Z",
  "description": "there is NO exit leading east. Walls are completelly broken",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "63e4936104e228bfafb20aee523547f3",
  "rooms": [
    {
      "authored": {
        "centre": [
          248,
          -172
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
          248,
          -172,
          0.449643343687057
        ]
      },
      "key": "mume:7600984",
      "map_id": "93651",
      "mmapper_cell": [
        234,
        -182,
        0
      ],
      "name": "Inside a Small Stone Building"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:04:36.142Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
