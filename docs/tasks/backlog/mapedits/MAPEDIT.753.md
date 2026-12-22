---
id: "MAPEDIT.753"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "f0a184f44a2fe753e7a71ae0ea139217"
requested_at: "2026-11-14T16:49:37Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:58:58Z"}
---

# MAPEDIT.753 — There are walls on the west. City walls. or house walls, hanging in the air. This needs to be fixed 

## Request and captured context

```json
{
  "context": {
    "current_room": "15279",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "15279"
  },
  "created_at": "2026-11-14T16:49:37Z",
  "description": "There are walls on the west. City walls. or house walls, hanging in the air. This needs to be fixed and removed",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f0a184f44a2fe753e7a71ae0ea139217",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -150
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
          377,
          -150,
          24.8165760040283
        ]
      },
      "key": "mume:16490480",
      "map_id": "15279",
      "mmapper_cell": [
        377,
        -150,
        0
      ],
      "name": "Mountain Trail"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:49:52.887Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): needs the user: the captures of 15279 (Mountain Trail) show rock walls and a grey slab floating over the trail's east side, no walls hanging on the west; which element is meant?

## Root cause (2026-12-02)

Covered by FIX.792 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1371 (Wall blocks named by one edge spread to the natural sides of the same run).
