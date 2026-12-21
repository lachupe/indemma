---
id: "MAPEDIT.727"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "66e1e38f95c5ff5291e2a255a6c9c989"
requested_at: "2026-11-14T16:00:50Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:59:20Z"}
---

# MAPEDIT.727 — this floor looks silly, plain city paved load like squarish floor in the middle of the plain. I gues

## Request and captured context

```json
{
  "context": {
    "current_room": "5049",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5049"
  },
  "created_at": "2026-11-14T16:00:50Z",
  "description": "this floor looks silly, plain city paved load like squarish floor in the middle of the plain. I guess we need a special terrain type here - ruins, rubble and mostly in the south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "66e1e38f95c5ff5291e2a255a6c9c989",
  "rooms": [
    {
      "authored": {
        "centre": [
          265,
          -80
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
          265,
          -80,
          1.02836275100708
        ]
      },
      "key": "mume:7301378",
      "map_id": "5049",
      "mmapper_cell": [
        265,
        -80,
        0
      ],
      "name": "Before the Castle Gate"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T16:00:55.539Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
