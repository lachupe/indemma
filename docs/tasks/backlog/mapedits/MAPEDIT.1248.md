---
id: "MAPEDIT.1248"
kind: "mapedit"
status: "superseded"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0187f625e9e33eed040966c23ce1282b"
requested_at: "2026-11-26T22:51:25Z"
closed: "2026-12-01"
---

# MAPEDIT.1248 — flicker BELOW the pier

## Request and captured context

```json
{
  "context": {
    "current_room": "1618",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1618"
  },
  "created_at": "2026-11-26T22:51:25Z",
  "description": "flicker BELOW the pier",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "0187f625e9e33eed040966c23ce1282b",
  "rooms": [
    {
      "authored": {
        "centre": [
          45,
          -81
        ],
        "frame": "space:the-grey-havens",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-grey-havens",
        "position": [
          45,
          -81,
          0
        ]
      },
      "key": "mume:14514991",
      "map_id": "1618",
      "mmapper_cell": [
        45,
        -81,
        0
      ],
      "name": "Fishing Pier"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-26T22:51:31.128Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Superseded 2026-12-01 (ticket cleanup)

Duplicate of MAPEDIT.913 (the older record): the same room (mume:14514991) and the same ask, the ground flickering under the pier. The work continues there.
