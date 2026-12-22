---
id: "MAPEDIT.1057"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f76513eccf055e4e029df4548ba52bf0"
requested_at: "2026-11-19T00:25:13Z"
closed: "2026-11-20"
---

# MAPEDIT.1057 — place this room 1s, next to parent

## Request and captured context

```json
{
  "context": {
    "current_room": "107037",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107037"
  },
  "created_at": "2026-11-19T00:25:13Z",
  "description": "place this room 1s, next to parent",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f76513eccf055e4e029df4548ba52bf0",
  "rooms": [
    {
      "authored": {
        "centre": [
          524,
          -86
        ],
        "frame": "space:inside-a-dark-trunk",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:inside-a-dark-trunk",
        "position": [
          524,
          -86,
          1
        ]
      },
      "key": "mume:4767991",
      "map_id": "107037",
      "mmapper_cell": [
        532,
        -90,
        0
      ],
      "name": "Tunnel around a Huge, Gnarled Trunk"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:25:18.243Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Tunnel around a Huge, Gnarled Trunk 107037 is placed a cell south (524,-87, storey 1), beside Webbed Junction 106922, its way south. Its ways up and down (107038, 107039) are no longer stacked and are drawn beside. Spec hand_20261119_mirkwood_west.json. Undo: drop the 107037 line. Visual acceptance: pending.
