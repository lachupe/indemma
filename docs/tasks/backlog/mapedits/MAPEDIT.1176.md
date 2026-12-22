---
id: "MAPEDIT.1176"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3d09694c738f0088f56949297a2dc165"
requested_at: "2026-11-25T22:23:33Z"
closed: "2026-12-11"
---

# MAPEDIT.1176 — this room somehow is still rocking old cave walls

## Request and captured context

```json
{
  "context": {
    "current_room": "5595",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5595"
  },
  "created_at": "2026-11-25T22:23:33Z",
  "description": "this room somehow is still rocking old cave walls",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "3d09694c738f0088f56949297a2dc165",
  "rooms": [
    {
      "authored": {
        "centre": [
          324,
          -71
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          324,
          -71,
          -1
        ]
      },
      "key": "mume:14805821",
      "map_id": "5595",
      "mmapper_cell": [
        324,
        -70,
        0
      ],
      "name": "Granite Chamber"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:23:38.889Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
