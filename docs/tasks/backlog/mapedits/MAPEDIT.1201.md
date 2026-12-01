---
id: "MAPEDIT.1201"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "464a1578a045dd9102bdc50350c252bb"
requested_at: "2026-11-25T22:51:34Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1201 — erm. The cave has no exit, i mean no opening to the east. There is no door or something

## Request and captured context

```json
{
  "context": {
    "current_room": "101112",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101112"
  },
  "created_at": "2026-11-25T22:51:34Z",
  "description": "erm. The cave has no exit, i mean no opening to the east. There is no door or something",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "464a1578a045dd9102bdc50350c252bb",
  "rooms": [
    {
      "authored": {
        "centre": [
          340,
          -67
        ],
        "frame": "space:a-secret-cave",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-secret-cave",
        "position": [
          340,
          -67,
          0
        ]
      },
      "key": "mume:7066852",
      "map_id": "101112",
      "mmapper_cell": [
        340,
        -67,
        0
      ],
      "name": "A Secret Cave"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:51:39.886Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
