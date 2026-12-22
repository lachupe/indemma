---
id: "MAPEDIT.1080"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "bf5a88c09837a8271dd1b4a160db013d"
requested_at: "2026-11-19T01:14:59Z"
closed: "2026-11-20"
---

# MAPEDIT.1080 — here one instance entrance north

## Request and captured context

```json
{
  "context": {
    "current_room": "112015",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112015"
  },
  "created_at": "2026-11-19T01:14:59Z",
  "description": "here one instance entrance north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "bf5a88c09837a8271dd1b4a160db013d",
  "rooms": [
    {
      "authored": {
        "centre": [
          582,
          -89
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
          582,
          -89,
          1.62279212474823
        ]
      },
      "key": "mume:9681438",
      "map_id": "112015",
      "mmapper_cell": [
        582,
        -89,
        0
      ],
      "name": "Dead-end in a Stygian Wood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:15:05.094Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The way north from Dead-end in a Stygian Wood 112015 into the fell forest instance has a thicket mouth of its own (portal icon thicket). Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
