---
id: "MAPEDIT.1175"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "0390258ef91f5b5d5deb1c737ac413c4"
requested_at: "2026-11-25T22:23:13Z"
closed: "2026-12-11"
---

# MAPEDIT.1175 — the room desc suggests this is a dwarven stonework? hewn?

## Request and captured context

```json
{
  "context": {
    "current_room": "5594",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5594"
  },
  "created_at": "2026-11-25T22:23:13Z",
  "description": "the room desc suggests this is a dwarven stonework? hewn?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "0390258ef91f5b5d5deb1c737ac413c4",
  "rooms": [
    {
      "authored": {
        "centre": [
          323,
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
          323,
          -71,
          -1
        ]
      },
      "key": "mume:11710299",
      "map_id": "5594",
      "mmapper_cell": [
        323,
        -70,
        0
      ],
      "name": "A Granite Passage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:23:18.906Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
