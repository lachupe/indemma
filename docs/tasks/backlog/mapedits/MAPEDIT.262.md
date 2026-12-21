---
id: "MAPEDIT.262"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "b78ee300af669390c993880c3da1551f"
requested_at: "2026-10-31T23:13:03Z"
stage: "in-progress"
branch: "mapedit/1221-pkg-1221"
worktree: "mume3d-me1221pkg"
stage_note: "Map-edit package 2026-12-21: edit written and reviewed, applied after 0.3.0, rides in the next shared bake"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221pkg", "branch": "mapedit/1221-pkg-1221", "started": "2026-12-21T21:58:57Z"}
---

# MAPEDIT.262 — this is rangers home IN A TREE, not a cave. exit is up

## Request and captured context

```json
{
  "context": {
    "current_room": "112597",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112597"
  },
  "created_at": "2026-10-31T23:13:03Z",
  "description": "this is rangers home IN A TREE, not a cave. exit is up",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b78ee300af669390c993880c3da1551f",
  "rooms": [
    {
      "authored": {
        "centre": [
          98.0,
          -93.0
        ],
        "frame": "space:ranger-s-home-in-a-large-tree",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:ranger-s-home-in-a-large-tree",
        "position": [
          98.0,
          -93.0,
          0.0
        ]
      },
      "key": "mume:4858946",
      "map_id": "112597",
      "mmapper_cell": [
        98,
        -93,
        0
      ],
      "name": "Ranger's Home in a Large Tree"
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

## Batch 2026-11-01

Not geometry: routed to FEAT.170 (tree rooms); the way in is up. See docs/tasks/mapedit-batch-2026-11-01/README.md.

Triage 2026-11-07 (map-edit coordinator): another track's: FEAT.170.

Epic: FEAT.272 (exits down and up), 2026-11-17

## Map-edit package 2026-12-21

One part belongs to FEAT.170; see its note of 2026-12-21.
