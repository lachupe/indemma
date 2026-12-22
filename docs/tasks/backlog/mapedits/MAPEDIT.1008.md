---
id: "MAPEDIT.1008"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e9131711fe403528c71f4d8c9b6a36a0"
requested_at: "2026-11-18T22:49:41Z"
closed: "2026-11-20"
---

# MAPEDIT.1008 — actually make this room an instance, free the space. below the fault has to connect with its eastern

## Request and captured context

```json
{
  "context": {
    "current_room": "113941",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "113941"
  },
  "created_at": "2026-11-18T22:49:41Z",
  "description": "actually make this room an instance, free the space. below the fault has to connect with its eastern part",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e9131711fe403528c71f4d8c9b6a36a0",
  "rooms": [
    {
      "authored": {
        "centre": [
          488,
          -136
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
          488,
          -136,
          3.1470787525177
        ]
      },
      "key": "mume:6021834",
      "map_id": "113941",
      "mmapper_cell": [
        488,
        -136,
        0
      ],
      "name": "Entangled Cavern"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:49:46.713Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Entangled Cavern 113941 a one-room instance (space:entangled-cavern), entered west from Dark Sinkhole 113942 (and by its hidden way up to 113938); its cell is free, and Jagged Fault 113966 is two cells deep (488,-137 and 488,-136) so the Fault beneath a Canopy west of it meets it while it still meets Jagged Fault 113965 east. Spec hand_20261119_dol_guldur.json. Undo: drop the entangled-cavern line and the 113966 line. Visual acceptance: pending.
