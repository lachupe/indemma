---
id: "MAPEDIT.206"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits"
request_id: "421eb835581ad6dfc350887f56856b57"
requested_at: "2026-10-31T12:54:40Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
stage: "handed-over"
branch: "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061"
worktree: "mume3d-me1221pkg"
stage_note: "map-edit package 2026-12-21, reviewed LAND"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221@65489570f3c4a5f215bd28389bff5fc1fb3b8061", "started": "2026-12-22T07:57:36Z"}
---

# MAPEDIT.206 — this is a tree-top outpost, i guess similar to that one we created for east of lorien location

## Request and captured context

```json
{
  "context": {
    "current_room": "111024",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111024"
  },
  "created_at": "2026-10-31T12:54:40Z",
  "description": "this is a tree-top outpost, i guess similar to that one we created for east of lorien location",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "421eb835581ad6dfc350887f56856b57",
  "rooms": [
    {
      "authored": {
        "centre": [
          55.0,
          -54.0
        ],
        "frame": "space:tree-top-outpost",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tree-top-outpost",
        "position": [
          55.0,
          -54.0,
          0.0
        ]
      },
      "key": "fp:f2a566dca43f",
      "map_id": "111024",
      "mmapper_cell": [
        55,
        -54,
        0
      ],
      "name": "Tree-top Outpost"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Batch 2026-10-31

The model is FEAT.170.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.170.

## Map-edit package 2026-12-21

One part belongs to FEAT.170; see its note of 2026-12-21.
