---
id: "MAPEDIT.1076"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3b5d8c35968a5b5185b2a66114580ed3"
requested_at: "2026-11-19T01:12:48Z"
closed: "2026-11-20"
---

# MAPEDIT.1076 — this, 1w, 1wn also to the same instance

## Request and captured context

```json
{
  "context": {
    "current_room": "111992",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111992"
  },
  "created_at": "2026-11-19T01:12:48Z",
  "description": "this, 1w, 1wn also to the same instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3b5d8c35968a5b5185b2a66114580ed3",
  "rooms": [
    {
      "authored": {
        "centre": [
          585,
          -93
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
          585,
          -93,
          2.21127724647522
        ]
      },
      "key": "mume:1527984",
      "map_id": "111992",
      "mmapper_cell": [
        585,
        -93,
        0
      ],
      "name": "In the Shadow of a Fell Tree"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:12:53.686Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): 111992, 1w 111989 and 1wn 111990 are in the same instance (space:fell-stygian-forest). Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
