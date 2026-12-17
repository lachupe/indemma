---
id: "MAPEDIT.1246"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e96f89a985900b0c336ee5ccc5e2d219"
requested_at: "2026-11-26T22:12:20Z"
---

# MAPEDIT.1246 — wrong cave used for the entrance - it should be that one cave with two openings

## Request and captured context

```json
{
  "context": {
    "current_room": "104782",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "104782"
  },
  "created_at": "2026-11-26T22:12:20Z",
  "description": "wrong cave used for the entrance - it should be that one cave with two openings",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "e96f89a985900b0c336ee5ccc5e2d219",
  "rooms": [
    {
      "authored": {
        "centre": [
          511,
          -79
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
          -79,
          2.1144700050354
        ]
      },
      "key": "mume:4284898",
      "map_id": "104782",
      "mmapper_cell": [
        511,
        -79,
        0
      ],
      "name": "Tangled Bushes"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T22:12:30.513Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
