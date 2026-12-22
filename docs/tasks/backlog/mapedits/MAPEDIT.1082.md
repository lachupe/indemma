---
id: "MAPEDIT.1082"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8ceea55e986408f77d248c6518ed41b3"
requested_at: "2026-11-19T01:15:15Z"
closed: "2026-11-20"
---

# MAPEDIT.1082 — here one instance entrance south

## Request and captured context

```json
{
  "context": {
    "current_room": "111802",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111802"
  },
  "created_at": "2026-11-19T01:15:15Z",
  "description": "here one instance entrance south",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8ceea55e986408f77d248c6518ed41b3",
  "rooms": [
    {
      "authored": {
        "centre": [
          578,
          -86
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
          578,
          -86,
          2.2995924949646
        ]
      },
      "key": "mume:7744848",
      "map_id": "111802",
      "mmapper_cell": [
        578,
        -86,
        0
      ],
      "name": "Stygian Shadows beneath a Dark Canopy"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:15:21.281Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The way south from Stygian Shadows beneath a Dark Canopy 111802 into the fell forest instance has a thicket mouth (portal icon thicket). Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
