---
id: "MAPEDIT.880"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c520e176dd17bca6bf05ff8097d3753b"
requested_at: "2026-11-16T21:12:13Z"
closed: "2026-11-18"
---

# MAPEDIT.880 — north could be a better icon.

## Request and captured context

```json
{
  "context": {
    "current_room": "17242",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17242"
  },
  "created_at": "2026-11-16T21:12:13Z",
  "description": "north could be a better icon.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c520e176dd17bca6bf05ff8097d3753b",
  "rooms": [
    {
      "authored": {
        "centre": [
          186,
          -64
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          186,
          -64,
          1.26868212223053
        ]
      },
      "key": "mume:2918554",
      "map_id": "17242",
      "mmapper_cell": [
        186,
        -64,
        0
      ],
      "name": "Fish Market of Dwaling"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:12:18.312Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): The Dwaling square instance's icon is now `village` (TownModel.village(): the Shire's hobbit houses) instead of the plain cottage (spec hand_20261116_dwaling.json, applied with --force over hand_20261115_dwaling's entry). Proposed, not done: Dwaling as one miniature in place. Undo: drop the icon field. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
