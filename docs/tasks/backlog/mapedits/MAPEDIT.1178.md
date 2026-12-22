---
id: "MAPEDIT.1178"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c26b138db266e17600eaa12a2b2f5488"
requested_at: "2026-11-25T22:24:34Z"
closed: "2026-12-11"
---

# MAPEDIT.1178 — green moss is missing

## Request and captured context

```json
{
  "context": {
    "current_room": "5593",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5593"
  },
  "created_at": "2026-11-25T22:24:34Z",
  "description": "green moss is missing",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "c26b138db266e17600eaa12a2b2f5488",
  "rooms": [
    {
      "authored": {
        "centre": [
          322,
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
          322,
          -71,
          -1
        ]
      },
      "key": "mume:12691907",
      "map_id": "5593",
      "mmapper_cell": [
        322,
        -70,
        0
      ],
      "name": "Damp Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:24:39.303Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-10)

Covered by FIX.1062 (a reading's water and ground cover inside a room are never drawn). Close this map edit when that ticket's verification on this room passes.
