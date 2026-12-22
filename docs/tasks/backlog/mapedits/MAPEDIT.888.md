---
id: "MAPEDIT.888"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9b94d6806210c819efbabfd8eefdbb8c"
requested_at: "2026-11-16T21:16:37Z"
closed: "2026-11-18"
---

# MAPEDIT.888 — actually override - there is NO exit down here. This is a result of broken mapping.

## Request and captured context

```json
{
  "context": {
    "current_room": "97501",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "97501"
  },
  "created_at": "2026-11-16T21:16:37Z",
  "description": "actually override - there is NO exit down here. This is a result of broken mapping.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9b94d6806210c819efbabfd8eefdbb8c",
  "rooms": [
    {
      "authored": {
        "centre": [
          189,
          -78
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
          189,
          -78,
          0.63837468624115
        ]
      },
      "key": "mume:14135707",
      "map_id": "97501",
      "mmapper_cell": [
        189,
        -78,
        0
      ],
      "name": "East of the Bridge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:16:42.254Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (2026-11-17, mapedit/batch-875): New hand field `no_exits` {direction: evidence} (LayoutPipeline.drop_no_exits(), read in OverlaySchema; test tests/no_exits_smoke.gd): 97501's UNMAPPED way down is taken out of the room before anything reads it (spec hand_20261116_east_bridge.json). Undo: drop the line. Not seen on a picture: preview bakes were forbidden on 2026-11-17 (the user: "I will test later"); the user tests after the landing. Batch: mapedit/batch-875.
