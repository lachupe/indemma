---
id: "MAPEDIT.830"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6511018bed37eb4cf001bc2b382ceab4"
requested_at: "2026-11-15T01:04:57Z"
closed: "2026-11-17"
---

# MAPEDIT.830 — place this room in the same instance as 93648 and next to it (north of it)

## Request and captured context

```json
{
  "context": {
    "current_room": "93650",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "93650"
  },
  "created_at": "2026-11-15T01:04:57Z",
  "description": "place this room in the same instance as 93648 and next to it (north of it)",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6511018bed37eb4cf001bc2b382ceab4",
  "rooms": [
    {
      "authored": {
        "centre": [
          229,
          -177
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          229,
          -177,
          0
        ]
      },
      "key": "mume:14306091",
      "map_id": "93650",
      "mmapper_cell": [
        234,
        -183,
        0
      ],
      "name": "Muddy Cellar"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:05:02.275Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Muddy Cellar 93650 stands north of In a Long, Dark Corridor 93648 (230,-186, storey 2) in the dungeons' instance; the way north meets.
Batch: tools/place_by_hand/hand_20261115_tharbad_dungeon.json (spec hand-20261115-tharbad-dungeon); undo: drop its line. Visual acceptance: pending.
