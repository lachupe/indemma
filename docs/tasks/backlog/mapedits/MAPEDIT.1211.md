---
id: "MAPEDIT.1211"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d1c0193e23941e006bd74d7eafc1f6d9"
requested_at: "2026-11-25T23:26:26Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1211 — this room has part of the northern rooms ladder going up. it sticks through

## Request and captured context

```json
{
  "context": {
    "current_room": "109518",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109518"
  },
  "created_at": "2026-11-25T23:26:26Z",
  "description": "this room has part of the northern rooms ladder going up. it sticks through",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "d1c0193e23941e006bd74d7eafc1f6d9",
  "rooms": [
    {
      "authored": {
        "centre": [
          354,
          -38
        ],
        "frame": "space:the-troll-warrens",
        "size": [
          1,
          1
        ],
        "storey": -5
      },
      "display": {
        "frame": "space:the-troll-warrens",
        "position": [
          354,
          -38,
          -5
        ]
      },
      "key": "mume:10915372",
      "map_id": "109518",
      "mmapper_cell": [
        360,
        -29,
        0
      ],
      "name": "Edge of an Underground Basin"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:26:31.973Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Track: FEAT.272 (ways up and down, 2026-11-29)
