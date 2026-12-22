---
id: "MAPEDIT.998"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ea5bf83f9f43179e3f4105c7a653b909"
requested_at: "2026-11-18T22:20:09Z"
closed: "2026-11-20"
---

# MAPEDIT.998 — i'd say this has to be BELOW the upper room, storey down, may be an instance

## Request and captured context

```json
{
  "context": {
    "current_room": "115599",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "115599"
  },
  "created_at": "2026-11-18T22:20:09Z",
  "description": "i'd say this has to be BELOW the upper room, storey down, may be an instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ea5bf83f9f43179e3f4105c7a653b909",
  "rooms": [
    {
      "authored": {
        "centre": [
          505,
          -146
        ],
        "frame": "space:rotting-vegetation",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          504,
          -146,
          1.78158962726593
        ]
      },
      "key": "mume:6526723",
      "map_id": "115599",
      "mmapper_cell": [
        504,
        -146,
        -1
      ],
      "name": "Soggy Hole"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:20:14.867Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The rule's two-room miniature space:rotting-vegetation is turned down (it drew Soggy Hole 115599 beside Rotting Vegetation 115597 in one cell); Rotting Vegetation stands at its own cell and Soggy Hole is a one-room instance space:soggy-hole under it, entered by the way down (a stairwell front). Spec hand_20261119_dol_guldur.json. Undo: drop the rotting-vegetation and soggy-hole lines. Visual acceptance: pending.
