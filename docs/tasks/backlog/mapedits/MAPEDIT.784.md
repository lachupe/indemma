---
id: "MAPEDIT.784"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "873f5008c26b1bd93da2cd60f41bd3f5"
requested_at: "2026-11-14T23:49:24Z"
closed: "2026-11-17"
---

# MAPEDIT.784 — squeeze this room into the room 1e

## Request and captured context

```json
{
  "context": {
    "current_room": "8038",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8038"
  },
  "created_at": "2026-11-14T23:49:24Z",
  "description": "squeeze this room into the room 1e",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "873f5008c26b1bd93da2cd60f41bd3f5",
  "rooms": [
    {
      "authored": {
        "centre": [
          394,
          -29
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          394,
          -29,
          -2
        ]
      },
      "key": "mume:11708535",
      "map_id": "8038",
      "mmapper_cell": [
        394,
        -27,
        0
      ],
      "name": "Jeweller"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:49:29.313Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Jeweller 8038 is squashed into The Courtyard 8004 east of it, side by side at half the cell (Jeweller 394.5-395, Courtyard 395-395.5).
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop both lines. Visual acceptance: pending.
