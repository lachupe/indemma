---
id: "MAPEDIT.1053"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5db5659daf660255e39080be5d8ec507"
requested_at: "2026-11-19T00:20:07Z"
closed: "2026-11-20"
---

# MAPEDIT.1053 — at least this room may be placed S E i think. north / south connection os solid here

## Request and captured context

```json
{
  "context": {
    "current_room": "106928",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106928"
  },
  "created_at": "2026-11-19T00:20:07Z",
  "description": "at least this room may be placed S E i think. north / south connection os solid here",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5db5659daf660255e39080be5d8ec507",
  "rooms": [
    {
      "authored": {
        "centre": [
          520,
          -88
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
          520,
          -88,
          1
        ]
      },
      "key": "mume:9039728",
      "map_id": "106928",
      "mmapper_cell": [
        528,
        -92,
        0
      ],
      "name": "Inside a Dark Trunk"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:20:12.413Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Inside a Dark Trunk 106928 is placed a cell south and a cell east in the trunk's frame (space:inside-a-dark-trunk, 521,-89, storey 1), straight south of Inside a Dark Trunk 106925, its way north. Its way east to 106924 stays a cell off. Spec hand_20261119_mirkwood_west.json. Undo: drop the 106928 line. Visual acceptance: pending.
