---
id: "MAPEDIT.1234"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5ae7cea159a0ee32336be2670cad0dc8"
requested_at: "2026-11-25T23:56:46Z"
closed: "2026-11-28"
---

# MAPEDIT.1234 — make inside an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "118314",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "118314"
  },
  "created_at": "2026-11-25T23:56:46Z",
  "description": "make inside an instance",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "5ae7cea159a0ee32336be2670cad0dc8",
  "rooms": [
    {
      "authored": {
        "centre": [
          362,
          -112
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
          362,
          -112,
          1.27717387676239
        ]
      },
      "key": "mume:11128425",
      "map_id": "118314",
      "mmapper_cell": [
        362,
        -112,
        0
      ],
      "name": "Smuggler's Hovel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:56:51.916Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
