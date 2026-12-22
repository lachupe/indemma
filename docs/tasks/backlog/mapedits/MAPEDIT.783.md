---
id: "MAPEDIT.783"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e8e296ad8d2c5db1ffdebe67b847fae1"
requested_at: "2026-11-14T23:49:08Z"
closed: "2026-11-17"
---

# MAPEDIT.783 — nevermind previous ticket about this room, squeeze this room into the room 1w

## Request and captured context

```json
{
  "context": {
    "current_room": "8042",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8042"
  },
  "created_at": "2026-11-14T23:49:08Z",
  "description": "nevermind previous ticket about this room, squeeze this room into the room 1w",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e8e296ad8d2c5db1ffdebe67b847fae1",
  "rooms": [
    {
      "authored": {
        "centre": [
          393,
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
          393,
          -27,
          -2
        ]
      },
      "key": "mume:15727070",
      "map_id": "8042",
      "mmapper_cell": [
        393,
        -25,
        0
      ],
      "name": "The Rivendell Stables"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:49:13.391Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Rivendell Stables 8042 are squashed into A Large Field 96836 west of it, side by side at half the cell (Field 391.5-392, Stables 392-392.5).
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop both lines. Visual acceptance: pending.
