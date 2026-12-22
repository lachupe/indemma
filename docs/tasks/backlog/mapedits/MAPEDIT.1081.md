---
id: "MAPEDIT.1081"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "5aee3e4dd47ea8389003f5b80de3544e"
requested_at: "2026-11-19T01:15:06Z"
closed: "2026-11-20"
---

# MAPEDIT.1081 — here one instance entrance north

## Request and captured context

```json
{
  "context": {
    "current_room": "111782",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111782"
  },
  "created_at": "2026-11-19T01:15:06Z",
  "description": "here one instance entrance north",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "5aee3e4dd47ea8389003f5b80de3544e",
  "rooms": [
    {
      "authored": {
        "centre": [
          578,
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
          578,
          -89,
          1.6771399974823
        ]
      },
      "key": "mume:2052126",
      "map_id": "111782",
      "mmapper_cell": [
        578,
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
    "received_at": "2026-11-19T01:15:11.360Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The way north from Dead-end in a Stygian Wood 111782 into the fell forest instance has a thicket mouth (portal icon thicket). Spec hand_20261119_mirkwood_east.json. Undo: drop the fell-stygian-forest line. Visual acceptance: pending.
