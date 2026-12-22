---
id: "MAPEDIT.782"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "83cdc58524c3f1e4debcdc8f7a1eed7a"
requested_at: "2026-11-14T23:48:53Z"
closed: "2026-11-17"
---

# MAPEDIT.782 — nevermind previous ticket, squeeze this room into the room 1e

## Request and captured context

```json
{
  "context": {
    "current_room": "8039",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8039"
  },
  "created_at": "2026-11-14T23:48:53Z",
  "description": "nevermind previous ticket, squeeze this room into the room 1e",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "83cdc58524c3f1e4debcdc8f7a1eed7a",
  "rooms": [
    {
      "authored": {
        "centre": [
          394,
          -27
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
          -27,
          -2
        ]
      },
      "key": "mume:7912360",
      "map_id": "8039",
      "mmapper_cell": [
        394,
        -25,
        0
      ],
      "name": "Herbalist"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:48:58.758Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Herbalist 8039 is squashed into The Courtyard 114373 east of it, the two side by side at half the cell (Herbalist 394.5-395, Courtyard 395-395.5).
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop both lines. Visual acceptance: pending.
