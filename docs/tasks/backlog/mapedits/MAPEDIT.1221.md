---
id: "MAPEDIT.1221"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "80f96177bd880b31842554711280fc63"
requested_at: "2026-11-25T23:31:58Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T08:00:20Z"}
---

# MAPEDIT.1221 — place where it belongs, below up exit

## Request and captured context

```json
{
  "context": {
    "current_room": "109832",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109832"
  },
  "created_at": "2026-11-25T23:31:58Z",
  "description": "place where it belongs, below up exit",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "80f96177bd880b31842554711280fc63",
  "rooms": [
    {
      "authored": {
        "centre": [
          366,
          -4
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -6
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          366,
          -4,
          -6
        ]
      },
      "key": "mume:8092807",
      "map_id": "109832",
      "mmapper_cell": [
        366,
        -4,
        0
      ],
      "name": "Rancid Pond"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:31:59.727Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: the pond strip 109832-109834 has two up ways (to 109828 and to 109835) that cannot both meet; needs a decision. Not staged.

Track: FEAT.272 (ways up and down, 2026-11-29)


## Map-edit batch 2026-12-01 (mapedit/place-exits-1201)

Grown past a map-edit batch: see MAPEDIT.1214's note (the Trollshaws space has 18 split up/down pairs; the pond strip 109832-109834 needs 109828 over the pond and 109835 over 109834, 4 cells apart along a 2-cell strip). One job for the troll caves. Not staged.
