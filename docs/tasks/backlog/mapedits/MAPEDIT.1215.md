---
id: "MAPEDIT.1215"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "d361a9aaeba61a81ea40530a42905317"
requested_at: "2026-11-25T23:28:27Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T08:00:17Z"}
---

# MAPEDIT.1215 — also, move close to its parent

## Request and captured context

```json
{
  "context": {
    "current_room": "109785",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109785"
  },
  "created_at": "2026-11-25T23:28:27Z",
  "description": "also, move close to its parent",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "d361a9aaeba61a81ea40530a42905317",
  "rooms": [
    {
      "authored": {
        "centre": [
          360,
          -13
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          360,
          -13,
          -3
        ]
      },
      "key": "mume:11814178",
      "map_id": "109785",
      "mmapper_cell": [
        370,
        -13,
        0
      ],
      "name": "Confluence of Tunnels"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:28:32.245Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: 'its parent' unclear; its north way is a 2-cell jump and its down way is already beside. Not staged.
