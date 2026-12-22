---
id: "MAPEDIT.1078"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1f66926cc6f9b2447a01dd354b4d6a88"
requested_at: "2026-11-19T01:13:39Z"
closed: "2026-11-20"
---

# MAPEDIT.1078 — this, 1e and 1en also to the same instance

## Request and captured context

```json
{
  "context": {
    "current_room": "112012",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112012"
  },
  "created_at": "2026-11-19T01:13:39Z",
  "description": "this, 1e and 1en also to the same instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1f66926cc6f9b2447a01dd354b4d6a88",
  "rooms": [
    {
      "authored": {
        "centre": [
          586,
          -92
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
          586,
          -92,
          2.06182074546814
        ]
      },
      "key": "mume:16608286",
      "map_id": "112012",
      "mmapper_cell": [
        586,
        -92,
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
    "received_at": "2026-11-19T01:13:44.397Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): 112012, 1e 112009 and 1en 112010 are in the same instance (space:fell-stygian-forest). Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
