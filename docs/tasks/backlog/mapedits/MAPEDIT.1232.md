---
id: "MAPEDIT.1232"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "997be259291a2a0f319f4ba20875990a"
requested_at: "2026-11-25T23:55:47Z"
closed: "2026-12-12"
---

# MAPEDIT.1232 — cave, should be converted

## Request and captured context

```json
{
  "context": {
    "current_room": "16173",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "16173"
  },
  "created_at": "2026-11-25T23:55:47Z",
  "description": "cave, should be converted",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "997be259291a2a0f319f4ba20875990a",
  "rooms": [
    {
      "authored": {
        "centre": [
          375.25,
          -112
        ],
        "frame": "",
        "size": [
          0.5,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          375,
          -112,
          2.9245924949646
        ]
      },
      "key": "mume:1980158",
      "map_id": "16173",
      "mmapper_cell": [
        375,
        -113,
        0
      ],
      "name": "A Wide Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:55:52.767Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk triage of the maybe-covered mapedits); not re-verified by picture.
