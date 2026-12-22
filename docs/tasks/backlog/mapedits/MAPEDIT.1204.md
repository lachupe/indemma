---
id: "MAPEDIT.1204"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "d8bc91de69e053dbc35a7560ea291eb4"
requested_at: "2026-11-25T22:53:11Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T08:00:01Z"}
---

# MAPEDIT.1204 — i'd make it an instance, with proper tower design and towertop

## Request and captured context

```json
{
  "context": {
    "current_room": "5995",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5995"
  },
  "created_at": "2026-11-25T22:53:11Z",
  "description": "i'd make it an instance, with proper tower design and towertop",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "d8bc91de69e053dbc35a7560ea291eb4",
  "rooms": [
    {
      "authored": {
        "centre": [
          346,
          -65
        ],
        "frame": "space:a-dirty-livingroom",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          346,
          -65,
          1.81895649433136
        ]
      },
      "key": "mume:4745612",
      "map_id": "5995",
      "mmapper_cell": [
        346,
        -65,
        0
      ],
      "name": "A Dirty Livingroom"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:53:16.274Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): asks for an instance with a proper tower design and tower top (space:a-dirty-livingroom, 5 storeys): a tower model and its storeys, not a simple hand line. Left open.
