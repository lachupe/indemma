---
id: "MAPEDIT.787"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "11856b6275cc71442dc30ac4c9ccc993"
requested_at: "2026-11-14T23:51:25Z"
closed: "2026-11-17"
---

# MAPEDIT.787 — make this room normal size

## Request and captured context

```json
{
  "context": {
    "current_room": "111247",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111247"
  },
  "created_at": "2026-11-14T23:51:25Z",
  "description": "make this room normal size",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "11856b6275cc71442dc30ac4c9ccc993",
  "rooms": [
    {
      "authored": {
        "centre": [
          394,
          -27
        ],
        "frame": "space:rivendell-2",
        "size": [
          3,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          394,
          -27,
          -1
        ]
      },
      "key": "mume:9976175",
      "map_id": "111247",
      "mmapper_cell": [
        395,
        -13,
        0
      ],
      "name": "Grand Hallway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:51:31.018Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Grand Hallway 111247 is one cell (395,-27, storey -1); its way west to the Stairway 8050 now leaves a gap of two cells (an arrow).
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop its line. Visual acceptance: pending.
