---
id: "MAPEDIT.1055"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f26118b0cbe7cfb1cda7f746887545a0"
requested_at: "2026-11-19T00:23:52Z"
closed: "2026-11-20"
---

# MAPEDIT.1055 — move this room 1e

## Request and captured context

```json
{
  "context": {
    "current_room": "112317",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112317"
  },
  "created_at": "2026-11-19T00:23:52Z",
  "description": "move this room 1e",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f26118b0cbe7cfb1cda7f746887545a0",
  "rooms": [
    {
      "authored": {
        "centre": [
          522,
          -92
        ],
        "frame": "space:inside-a-dark-trunk",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:inside-a-dark-trunk",
        "position": [
          522,
          -92,
          0
        ]
      },
      "key": "mume:3241593",
      "map_id": "112317",
      "mmapper_cell": [
        522,
        -92,
        0
      ],
      "name": "Bend around a Massive Trunk"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:23:57.819Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Bend around a Massive Trunk 112317 is placed a cell east (523,-92), beside Webs among the Trees 106512, its way east. Its way up to Pocket of Air 112318 is no longer stacked and is drawn as a way beside. Spec hand_20261119_mirkwood_west.json. Undo: drop the 112317 line. Visual acceptance: pending.
