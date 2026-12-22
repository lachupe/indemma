---
id: "MAPEDIT.223"
kind: "mapedit"
status: "superseded"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a5fc6a77e79ef0ad1e0200c0afa54f2e"
requested_at: "2026-10-31T14:05:11Z"
closed: "2026-11-01"
---

# MAPEDIT.223 — this probably needs to be an instance instead. This is not a house. It's a cave with square walls, w

## Request and captured context

```json
{
  "context": {
    "current_room": "1322",
    "overlay_path": "res://data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "1322"
  },
  "created_at": "2026-10-31T14:05:11Z",
  "description": "this probably needs to be an instance instead. This is not a house. It's a cave with square walls, which makes it as square outside. Proper solution right now is to make it an instance and replace the outside with hill, rock or whatever the right terrain is",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a5fc6a77e79ef0ad1e0200c0afa54f2e",
  "rooms": [
    {
      "authored": {
        "centre": [
          76.0,
          -68.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          76.0,
          -68.0,
          1.47418475151062
        ]
      },
      "key": "mume:598193",
      "map_id": "1322",
      "mmapper_cell": [
        76,
        -68,
        0
      ],
      "name": "Secret Way"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Superseded (2026-10-31 batch review)

merged into MAPEDIT.225, the user's full plan for 1322 and the outpost (1322 an instance, its cell a hill).
