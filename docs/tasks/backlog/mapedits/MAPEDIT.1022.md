---
id: "MAPEDIT.1022"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1c26cc0e0d5d462e77ecb52bde859631"
requested_at: "2026-11-18T23:49:21Z"
closed: "2026-11-20"
---

# MAPEDIT.1022 — make this an instance all rooms, exit up is entrance

## Request and captured context

```json
{
  "context": {
    "current_room": "9718",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9718"
  },
  "created_at": "2026-11-18T23:49:21Z",
  "description": "make this an instance all rooms, exit up is entrance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1c26cc0e0d5d462e77ecb52bde859631",
  "rooms": [
    {
      "authored": {
        "centre": [
          504,
          -61
        ],
        "frame": "space:a-dusty-entrance-hall",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:a-dusty-entrance-hall",
        "position": [
          504,
          -61,
          0
        ]
      },
      "key": "fp:3d633573d8cd",
      "map_id": "9718",
      "mmapper_cell": [
        504,
        -61,
        0
      ],
      "name": "A Dusty Entrance Hall"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:49:26.900Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: A Dusty Entrance Hall's six rooms an instance, the way in the way down from Soakedfeet Hill 9722 (the hall's up). Undo: drop the line. Visual acceptance: pending.
