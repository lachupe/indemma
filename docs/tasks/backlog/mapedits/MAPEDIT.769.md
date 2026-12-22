---
id: "MAPEDIT.769"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "a5db81ffb7b622b7f16c08c866317f9f"
requested_at: "2026-11-14T18:43:37Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:59:01Z"}
---

# MAPEDIT.769 — WTF happened here? The cliffs should be raising up, not this room dropping like 100m down all at onc

## Request and captured context

```json
{
  "context": {
    "current_room": "120469",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120469"
  },
  "created_at": "2026-11-14T18:43:37Z",
  "description": "WTF happened here? The cliffs should be raising up, not this room dropping like 100m down all at once. Also room to the east is 120600 and called Deep ditch. So what is happening here with terrain?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a5db81ffb7b622b7f16c08c866317f9f",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -105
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
          213,
          -105,
          0.365149468183517
        ]
      },
      "key": "mume:15714659",
      "map_id": "120469",
      "mmapper_cell": [
        213,
        -105,
        0
      ],
      "name": "Greenway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:43:46.500Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B7 (ground: the planes solve). Floors on today's bake: Greenway 120469 at 5.0, north 120468 10.7, south 120504 7.7, west 120471 15.3 (closed, a drop), east Deep Ditch 120600 11.0 (closed): the room is pulled down instead of the land round it rising. Left for the Caves session.

## Canyon rule 2026-12-21

The user decided the default: a walked path across a canyon goes down some, not much, and is never its deepest room (ADR 0451, built by FIX.1400). The hand lines in the map-edit package of 2026-12-21 stay for this place.
