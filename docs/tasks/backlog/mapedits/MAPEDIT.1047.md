---
id: "MAPEDIT.1047"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d901233e125996d6e3fa5ea3b2c7a9f4"
requested_at: "2026-11-19T00:11:16Z"
closed: "2026-11-28"
---

# MAPEDIT.1047 — the archway in this room may be removed, its about trees arching over the road

## Request and captured context

```json
{
  "context": {
    "current_room": "105930",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "105930"
  },
  "created_at": "2026-11-19T00:11:16Z",
  "description": "the archway in this room may be removed, its about trees arching over the road",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d901233e125996d6e3fa5ea3b2c7a9f4",
  "rooms": [
    {
      "authored": {
        "centre": [
          511,
          -78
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
          511,
          -78,
          2.12890625
        ]
      },
      "key": "mume:8402277",
      "map_id": "105930",
      "mmapper_cell": [
        511,
        -78,
        0
      ],
      "name": "The Entrance to Mirkwood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:11:21.711Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): the archway kind is suppressed in The Entrance to Mirkwood 105930 (spec simple_1127_edits.json); the capture after shows the stone arch gone, the trees and road stay. Undo: drop the line. Visual acceptance: pending.
