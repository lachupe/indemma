---
id: "MAPEDIT.1102"
kind: "mapedit"
status: "open"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "Mapedits batch processing"
request_id: "05d4c4f0783d61f72255f369db96eedb"
requested_at: "2026-11-19T23:51:20Z"
stage: "in-progress"
branch: "mapedit/1221-tree-village"
worktree: "mume3d-me1221i"
assignment: {"session": "f2e52c7c-4b4f-5760-984a-1531eee40cce", "name": "Mapedits batch processing", "machine": "archalpha", "worktree": "mume3d-me1221i", "branch": "mapedit/1221-tree-village", "started": "2026-12-21T20:30:33Z"}
---

# MAPEDIT.1102 — this rooms belong to be ABOVE the forest, above the exit down. This is like storey or two storey hig

## Request and captured context

```json
{
  "context": {
    "current_room": "11313",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11313"
  },
  "created_at": "2026-11-19T23:51:20Z",
  "description": "this rooms belong to be ABOVE the forest, above the exit down. This is like storey or two storey higher. COuld be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "05d4c4f0783d61f72255f369db96eedb",
  "rooms": [
    {
      "authored": {
        "centre": [
          216,
          -165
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
          216,
          -165,
          1.45126092433929
        ]
      },
      "key": "mume:14937029",
      "map_id": "11313",
      "mmapper_cell": [
        216,
        -165,
        0
      ],
      "name": "Entrance to a Tree Village"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T23:51:29.258Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.
