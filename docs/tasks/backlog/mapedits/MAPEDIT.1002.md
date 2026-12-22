---
id: "MAPEDIT.1002"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9fa15dab4034cb00f13d69627f65219d"
requested_at: "2026-11-18T22:31:26Z"
closed: "2026-11-20"
---

# MAPEDIT.1002 — this and western room also in the instance

## Request and captured context

```json
{
  "context": {
    "current_room": "114102",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114102"
  },
  "created_at": "2026-11-18T22:31:26Z",
  "description": "this and western room also in the instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9fa15dab4034cb00f13d69627f65219d",
  "rooms": [
    {
      "authored": {
        "centre": [
          482,
          -155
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
          482,
          -155,
          2.36328125
        ]
      },
      "key": "mume:10965007",
      "map_id": "114102",
      "mmapper_cell": [
        480,
        -154,
        0
      ],
      "name": "Labour Yard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:31:31.920Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Labour Yard 114102 and its western room Storage Room 114103 added to the Hidden Orkish Outpost instance (space:hidden-orkish-outpost). Spec hand_20261119_dol_guldur.json. Undo: drop the hidden-orkish-outpost line. Visual acceptance: pending.
