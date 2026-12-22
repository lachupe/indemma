---
id: "MAPEDIT.1075"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "7400d9904992983353d8ea853b2f6a97"
requested_at: "2026-11-19T01:12:25Z"
closed: "2026-11-20"
---

# MAPEDIT.1075 — also add this, 1s, 1sw, 1se, 2s to the same instance

## Request and captured context

```json
{
  "context": {
    "current_room": "112505",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112505"
  },
  "created_at": "2026-11-19T01:12:25Z",
  "description": "also add this, 1s, 1sw, 1se, 2s to the same instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "7400d9904992983353d8ea853b2f6a97",
  "rooms": [
    {
      "authored": {
        "centre": [
          585,
          -90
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
          -90,
          2.72163724899292
        ]
      },
      "key": "mume:14931460",
      "map_id": "112505",
      "mmapper_cell": [
        585,
        -90,
        0
      ],
      "name": "Thorns and Brambles in a Fell Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:12:30.827Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): 112505, 1s 112626, 1sw 112007, 1se 112613 and 2s 112501 are in the same instance (space:fell-stygian-forest). Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
