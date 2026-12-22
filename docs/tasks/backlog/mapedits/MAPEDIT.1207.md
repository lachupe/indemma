---
id: "MAPEDIT.1207"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "674820e451f33c7e895202c91b3e927d"
requested_at: "2026-11-25T23:07:39Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T08:00:04Z"}
---

# MAPEDIT.1207 — i think this and eastern rooms may also be a cave

## Request and captured context

```json
{
  "context": {
    "current_room": "110040",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110040"
  },
  "created_at": "2026-11-25T23:07:39Z",
  "description": "i think this and eastern rooms may also be a cave",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "674820e451f33c7e895202c91b3e927d",
  "rooms": [
    {
      "authored": {
        "centre": [
          357,
          -91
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
          357,
          -91,
          0
        ]
      },
      "key": "mume:7871354",
      "map_id": "110040",
      "mmapper_cell": [
        357,
        -91,
        0
      ],
      "name": "Smugglers' Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:07:46.337Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: keep open as is; no direction beyond the request itself yet.
