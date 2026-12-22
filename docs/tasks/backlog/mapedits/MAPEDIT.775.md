---
id: "MAPEDIT.775"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "76d4ec3ed190c289d6d1762918f8eee1"
requested_at: "2026-11-14T23:42:30Z"
closed: "2026-11-18"
---

# MAPEDIT.775 — also part of the legenhome

## Request and captured context

```json
{
  "context": {
    "current_room": "96874",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "96874"
  },
  "created_at": "2026-11-14T23:42:30Z",
  "description": "also part of the legenhome",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "76d4ec3ed190c289d6d1762918f8eee1",
  "rooms": [
    {
      "authored": {
        "centre": [
          398,
          -26
        ],
        "frame": "space:hunter-s-guild",
        "size": [
          1,
          1
        ],
        "storey": 1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          398,
          -27,
          -1
        ]
      },
      "key": "fp:2f56609e6aea",
      "map_id": "96874",
      "mmapper_cell": [
        398,
        -24,
        0
      ],
      "name": "Magica's Bedroom"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:42:35.841Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): Magica's Bedroom 96874 is part of the legend home space:magica-s-home with 96871-96873 (see MAPEDIT.774).
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop the home. Visual acceptance: pending.
