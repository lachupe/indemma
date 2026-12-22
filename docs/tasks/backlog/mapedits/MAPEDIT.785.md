---
id: "MAPEDIT.785"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4d96a406fcf7e83428f91b079d188bd7"
requested_at: "2026-11-14T23:51:11Z"
closed: "2026-11-18"
---

# MAPEDIT.785 — make this room normal size

## Request and captured context

```json
{
  "context": {
    "current_room": "8036",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8036"
  },
  "created_at": "2026-11-14T23:51:11Z",
  "description": "make this room normal size",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4d96a406fcf7e83428f91b079d188bd7",
  "rooms": [
    {
      "authored": {
        "centre": [
          390,
          -28
        ],
        "frame": "space:rivendell-2",
        "size": [
          3,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          390,
          -28,
          -2
        ]
      },
      "key": "mume:7546612",
      "map_id": "8036",
      "mmapper_cell": [
        387,
        -26,
        0
      ],
      "name": "Meeting of the Trails"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:51:17.250Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Meeting of the Trails 8036 is one cell (389,-28, storey -2); its way east to the Entrance 8037 now leaves a gap of two cells (an arrow until the row is re-laid).
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop its line. Visual acceptance: pending.
