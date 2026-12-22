---
id: "MAPEDIT.997"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "abec55af69c3f4f2647195f2886589de"
requested_at: "2026-11-18T22:17:33Z"
closed: "2026-11-20"
---

# MAPEDIT.997 — add to the souther instance and place next to souther room (all rooms i mean, move the block)

## Request and captured context

```json
{
  "context": {
    "current_room": "116189",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116189"
  },
  "created_at": "2026-11-18T22:17:33Z",
  "description": "add to the souther instance and place next to souther room (all rooms i mean, move the block)",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "abec55af69c3f4f2647195f2886589de",
  "rooms": [
    {
      "authored": {
        "centre": [
          512,
          -138
        ],
        "frame": "space:narrow-passage",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:narrow-passage",
        "position": [
          512,
          -138,
          0
        ]
      },
      "key": "mume:323452",
      "map_id": "116189",
      "mmapper_cell": [
        512,
        -138,
        0
      ],
      "name": "Narrow Passage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:17:38.606Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The block of Narrow Passage and the dragon's hoard (12 rooms, 116189-116193, 116210-116216) moved two cells south in the (now Dol Guldur) frame, so Narrow Passage 116189 meets Dirty Tunnel 115333, its way south. With MAPEDIT.996 it is the same instance. Spec hand_20261119_dol_guldur.json. Undo: drop the 12 MAPEDIT.997 room lines. Visual acceptance: pending.
