---
id: "MAPEDIT.1199"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "7b1e94ebd67a82d3df753865d525821b"
requested_at: "2026-11-25T22:50:00Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:01Z"}
---

# MAPEDIT.1199 — The desc states, this is a smoothly carved tunnel in a sandy (?) soil. So, i'd like sandy colours. a

## Request and captured context

```json
{
  "context": {
    "current_room": "101110",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101110"
  },
  "created_at": "2026-11-25T22:50:00Z",
  "description": "The desc states, this is a smoothly carved tunnel in a sandy (?) soil. So, i'd like sandy colours. and i guess if its well craften we should get some much more regular room sizes and smoothness? Pillars, for example are hidden in the soil atm. Also the pillars are of the wrong design i guess?",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "7b1e94ebd67a82d3df753865d525821b",
  "rooms": [
    {
      "authored": {
        "centre": [
          342,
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
          342,
          -67,
          0
        ]
      },
      "key": "mume:2676104",
      "map_id": "101110",
      "mmapper_cell": [
        342,
        -67,
        0
      ],
      "name": "A Hidden Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:50:05.869Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1388 (Wooden supports are drawn as columns).
