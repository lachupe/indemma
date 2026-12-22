---
id: "MAPEDIT.1004"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "37e7fa6e34ab4df4b9717b8e6fe9b6c9"
requested_at: "2026-11-18T22:32:45Z"
closed: "2026-11-20"
---

# MAPEDIT.1004 — this and southern room may be moved back to the parent room

## Request and captured context

```json
{
  "context": {
    "current_room": "114027",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114027"
  },
  "created_at": "2026-11-18T22:32:45Z",
  "description": "this and southern room may be moved back to the parent room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "37e7fa6e34ab4df4b9717b8e6fe9b6c9",
  "rooms": [
    {
      "authored": {
        "centre": [
          480,
          -159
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
          480,
          -159,
          2.74541449546814
        ]
      },
      "key": "mume:14343860",
      "map_id": "114027",
      "mmapper_cell": [
        480,
        -159,
        0
      ],
      "name": "Brush Maze"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:32:51.281Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Read: the parent room is the world room Lone Beech Tree's east way leads to (Worn Road 114024). Lone Beech Tree 114025 moved from the outpost's empty cells (480,-160) to west of Worn Road (483,-156); Brush Maze 114027 north of it in the south half of the garbage's old cell (483,-155.25, half deep), its hidden door north into the outpost's entrance. Spec hand_20261119_dol_guldur.json. Undo: drop the two MAPEDIT.1004 room lines and the outpost's portal line. Visual acceptance: pending.
