---
id: "MAPEDIT.1074"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "3302bf132348178a15c965dfccf92fb4"
requested_at: "2026-11-19T01:11:53Z"
closed: "2026-11-20"
---

# MAPEDIT.1074 — make this 3 rooms, this, 1w 1s and instance and place it west of 111768

## Request and captured context

```json
{
  "context": {
    "current_room": "112489",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112489"
  },
  "created_at": "2026-11-19T01:11:53Z",
  "description": "make this 3 rooms, this, 1w 1s and instance and place it west of 111768",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "3302bf132348178a15c965dfccf92fb4",
  "rooms": [
    {
      "authored": {
        "centre": [
          585,
          -88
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
          -88,
          2.3853600025177
        ]
      },
      "key": "mume:10094935",
      "map_id": "112489",
      "mmapper_cell": [
        585,
        -88,
        0
      ],
      "name": "Outskirt of a Fell, Stygian Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:11:58.425Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): New instance space:fell-stygian-forest (A Fell, Stygian Forest), whose main way is west from Stygian Depths 111768. It holds 112489, 1w 112490 and 1s 112497, together with the rooms of MAPEDIT.1075-1078 (16 in all). Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
