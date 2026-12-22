---
id: "MAPEDIT.786"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "cf106d2d27e96277f6defd484e04bead"
requested_at: "2026-11-14T23:51:14Z"
closed: "2026-11-17"
---

# MAPEDIT.786 — make this room normal size

## Request and captured context

```json
{
  "context": {
    "current_room": "8037",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8037"
  },
  "created_at": "2026-11-14T23:51:14Z",
  "description": "make this room normal size",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "cf106d2d27e96277f6defd484e04bead",
  "rooms": [
    {
      "authored": {
        "centre": [
          393,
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
          393,
          -28,
          -2
        ]
      },
      "key": "mume:10942769",
      "map_id": "8037",
      "mmapper_cell": [
        392,
        -26,
        0
      ],
      "name": "Entrance to the Last Homely Home"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:51:17.285Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Entrance to the Last Homely Home 8037 is one cell (392,-28, storey -2); its ways east (Courtyard 8007) and west (Meeting 8036) now leave a gap (arrows until the row is re-laid).
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop its line. Visual acceptance: pending.
