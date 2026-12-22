---
id: "MAPEDIT.1077"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2fc68b3070be5ff8e2e45a80be0953aa"
requested_at: "2026-11-19T01:13:02Z"
closed: "2026-11-20"
---

# MAPEDIT.1077 — this and 1w to the instance too

## Request and captured context

```json
{
  "context": {
    "current_room": "112001",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112001"
  },
  "created_at": "2026-11-19T01:13:02Z",
  "description": "this and 1w to the instance too",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2fc68b3070be5ff8e2e45a80be0953aa",
  "rooms": [
    {
      "authored": {
        "centre": [
          583,
          -91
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
          583,
          -91,
          2.33780574798584
        ]
      },
      "key": "mume:15553096",
      "map_id": "112001",
      "mmapper_cell": [
        583,
        -91,
        0
      ],
      "name": "Tangled Maze in a Fell Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:13:07.807Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): 112001 and 1w 112000 are in the same instance (space:fell-stygian-forest). Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
