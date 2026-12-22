---
id: "MAPEDIT.1003"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4df6ed030fc79638b760ac4161f7ef4a"
requested_at: "2026-11-18T22:31:36Z"
closed: "2026-12-02"
---

# MAPEDIT.1003 — this one too

## Request and captured context

```json
{
  "context": {
    "current_room": "114101",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "114101"
  },
  "created_at": "2026-11-18T22:31:36Z",
  "description": "this one too",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4df6ed030fc79638b760ac4161f7ef4a",
  "rooms": [
    {
      "authored": {
        "centre": [
          483,
          -155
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
          483,
          -155,
          2.36497950553894
        ]
      },
      "key": "mume:647885",
      "map_id": "114101",
      "mmapper_cell": [
        483,
        -155,
        0
      ],
      "name": "Giant Pile of Garbage"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T22:31:42.062Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Giant Pile of Garbage 114101 added to the same instance (its door north from Falling Ridge 114098 is a second way in). The outpost's entrance stands in the free north half of the cell the garbage left (483,-154.75), between Falling Ridge's door south and Brush Maze's hidden door north. Spec hand_20261119_dol_guldur.json. Undo: drop the hidden-orkish-outpost line. Visual acceptance: pending.

## Acceptance 2026-11-20: broken

The user's words (tools/accept.py, 2026-11-20-0231-no322.json):

> Place the room next to western room

Capture rooms: 114101, 1003

## Root cause (2026-12-02)

Covered by FIX.791 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.
