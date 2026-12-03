---
id: "MAPEDIT.1357"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2b33b934ea21d30ca19b3d03f1ea889c"
requested_at: "2026-12-02T23:51:44Z"
---

# MAPEDIT.1357 — The room info drawn details should be a developer enabled feature

## Request and captured context

```json
{
  "context": {
    "current_room": "102616",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "102616"
  },
  "created_at": "2026-12-02T23:51:44Z",
  "description": "The room info drawn details should be a developer enabled feature",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "picture": {
    "bytes": 124916,
    "camera": {
      "fov_degrees": 40,
      "heading_degrees": 0,
      "looking_down_degrees": 45.8,
      "position": [
        3122.5,
        12.35,
        -404.49
      ]
    },
    "format": "webp",
    "height": 800,
    "width": 1462
  },
  "request_id": "2b33b934ea21d30ca19b3d03f1ea889c",
  "rooms": [
    {
      "authored": {
        "centre": [
          221.25,
          -9
        ],
        "frame": "space:fornost-erain",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:fornost-erain",
        "position": [
          221,
          -9,
          0
        ]
      },
      "key": "mume:15795058",
      "map_id": "102616",
      "mmapper_cell": [
        224,
        -10,
        0
      ],
      "name": "Dining Hall of the Crown"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "2d367134",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-12-02T23:51:50.965Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
