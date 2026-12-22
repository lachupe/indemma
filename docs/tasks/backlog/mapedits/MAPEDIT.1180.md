---
id: "MAPEDIT.1180"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d3c3caf0afb0d3ed07998e2842440413"
requested_at: "2026-11-25T22:29:33Z"
closed: "2026-12-11"
---

# MAPEDIT.1180 — there got to be 4 windows looking out

## Request and captured context

```json
{
  "context": {
    "current_room": "5625",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5625"
  },
  "created_at": "2026-11-25T22:29:33Z",
  "description": "there got to be 4 windows looking out",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "d3c3caf0afb0d3ed07998e2842440413",
  "rooms": [
    {
      "authored": {
        "centre": [
          328,
          -65
        ],
        "frame": "space:the-last-bridge-fortress",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:the-last-bridge-fortress",
        "position": [
          328,
          -65,
          1
        ]
      },
      "key": "mume:7764429",
      "map_id": "5625",
      "mmapper_cell": [
        328,
        -64,
        0
      ],
      "name": "In the Bell-tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:29:38.397Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Waits on model: module:numenorean-wall-window (docs/model-requests.md, added 2026-12-01). Worker me-1201d: 5625 In the Bell-tower says "The four windows look out in the four directions"; no installed Numenorean wall module has a window (only the elven house kits do) and no hand field puts a window on a side, so the room waits on that module and a rule that gives a room whose words name windows one on each side they name.
