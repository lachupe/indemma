---
id: "MAPEDIT.1037"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "91aa539f0a57c897760c724cb8994d33"
requested_at: "2026-11-19T00:00:40Z"
closed: "2026-11-20"
---

# MAPEDIT.1037 — possibly better of as an instance, beorning home on the eastern flank

## Request and captured context

```json
{
  "context": {
    "current_room": "9547",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9547"
  },
  "created_at": "2026-11-19T00:00:40Z",
  "description": "possibly better of as an instance, beorning home on the eastern flank",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "91aa539f0a57c897760c724cb8994d33",
  "rooms": [
    {
      "authored": {
        "centre": [
          501,
          -73
        ],
        "frame": "space:humble-home",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "",
        "position": [
          499,
          -73,
          2.12123918533325
        ]
      },
      "key": "mume:8488284",
      "map_id": "9547",
      "mmapper_cell": [
        501,
        -73,
        -1
      ],
      "name": "Humble Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:00:45.780Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Spec tools/place_by_hand/hand_20261119_beorn_lands.json: the Humble Home an instance, from Small Plantation 9546. Undo: drop the line. Visual acceptance: pending.
