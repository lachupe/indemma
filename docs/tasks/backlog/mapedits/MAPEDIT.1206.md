---
id: "MAPEDIT.1206"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea47357c387cfd7436485ba7651426bc"
requested_at: "2026-11-25T23:03:39Z"
stage: "shots"
stage_note: "triage 2026-12-01: a landing or hand spec names it; verify pictures before the user"
---

# MAPEDIT.1206 — there is no tunnel to the south, south is the lake

## Request and captured context

```json
{
  "context": {
    "current_room": "110036",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110036"
  },
  "created_at": "2026-11-25T23:03:39Z",
  "description": "there is no tunnel to the south, south is the lake",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "ea47357c387cfd7436485ba7651426bc",
  "rooms": [
    {
      "authored": {
        "centre": [
          356,
          -92
        ],
        "frame": "space:smugglers-burrow",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:smugglers-burrow",
        "position": [
          356,
          -92,
          0
        ]
      },
      "key": "mume:14408757",
      "map_id": "110036",
      "mmapper_cell": [
        356,
        -92,
        0
      ],
      "name": "Landing"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:03:45.008Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
