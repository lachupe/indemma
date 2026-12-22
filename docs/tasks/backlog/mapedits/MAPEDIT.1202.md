---
id: "MAPEDIT.1202"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "0a9a13313abd80a9c128df7c3dad2c21"
requested_at: "2026-11-25T22:52:01Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:59:55Z"}
---

# MAPEDIT.1202 — this room has to be lower, on the ground literally

## Request and captured context

```json
{
  "context": {
    "current_room": "5993",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5993"
  },
  "created_at": "2026-11-25T22:52:01Z",
  "description": "this room has to be lower, on the ground literally",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "0a9a13313abd80a9c128df7c3dad2c21",
  "rooms": [
    {
      "authored": {
        "centre": [
          344,
          -65
        ],
        "frame": "space:a-dirty-livingroom",
        "size": [
          1,
          1
        ],
        "storey": 3
      },
      "display": {
        "frame": "",
        "position": [
          344,
          -65,
          4.81895637512207
        ]
      },
      "key": "mume:8168710",
      "map_id": "5993",
      "mmapper_cell": [
        344,
        -65,
        0
      ],
      "name": "Forest by a Dark Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:52:06.790Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): needs a look: Forest by a Dark Tower 5993 stands at 8.4 with its forest neighbours (7.9-8.3) in heights.json and has no hand line, so what stands high in the user's view (the dark tower's instance, space:a-dirty-livingroom, east of it, or the climb up to the canopy 17771) cannot be told from the data; an up way is another track's. Left open.
