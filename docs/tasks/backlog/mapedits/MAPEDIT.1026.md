---
id: "MAPEDIT.1026"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b7fdefb156ace84b963c0b15f4fafe00"
requested_at: "2026-11-18T23:53:03Z"
closed: "2026-11-20"
---

# MAPEDIT.1026 — place the upper rooms above this room

## Request and captured context

```json
{
  "context": {
    "current_room": "103781",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "103781"
  },
  "created_at": "2026-11-18T23:53:03Z",
  "description": "place the upper rooms above this room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b7fdefb156ace84b963c0b15f4fafe00",
  "rooms": [
    {
      "authored": {
        "centre": [
          510,
          -34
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
          510,
          -34,
          2.06351900100708
        ]
      },
      "key": "fp:3f7070ae67a1",
      "map_id": "103781",
      "mmapper_cell": [
        510,
        -34,
        0
      ],
      "name": "Dark Trees"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T23:53:08.305Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: Within the Forest Canopy 103782 and The Top of a Large Tree 103783 a storey and two straight over Dark Trees 103781. Undo: drop the two lines. Visual acceptance: pending.
