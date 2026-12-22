---
id: "MAPEDIT.780"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "797d2afe814f19d0ab63efe843af0031"
requested_at: "2026-11-14T23:47:33Z"
closed: "2026-11-17"
---

# MAPEDIT.780 — this room may take its full size

## Request and captured context

```json
{
  "context": {
    "current_room": "8048",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8048"
  },
  "created_at": "2026-11-14T23:47:33Z",
  "description": "this room may take its full size",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "797d2afe814f19d0ab63efe843af0031",
  "rooms": [
    {
      "authored": {
        "centre": [
          397,
          -13.75
        ],
        "frame": "space:mage-guild",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          397,
          -28,
          -1
        ]
      },
      "key": "mume:405728",
      "map_id": "8048",
      "mmapper_cell": [
        397,
        -14,
        0
      ],
      "name": "Mage Guild"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:47:38.703Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Mage Guild 8048 takes its whole cell in its miniature (1 x 1); A Simple Livingroom south of it is a legend home that takes no cell.
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop its line. Visual acceptance: pending.
