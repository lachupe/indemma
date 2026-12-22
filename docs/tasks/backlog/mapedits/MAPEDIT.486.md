---
id: "MAPEDIT.486"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "87b1480086951ac84f8b6e3c307c961c"
requested_at: "2026-11-07T17:21:23Z"
closed: "2026-11-20"
---

# MAPEDIT.486 — this room should be part of the southern instance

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
  "created_at": "2026-11-07T17:21:23Z",
  "description": "this room should be part of the southern instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "87b1480086951ac84f8b6e3c307c961c",
  "rooms": [
    {
      "authored": {
        "centre": [
          229.0,
          -177.0
        ],
        "frame": "space:the-dungeons-of-tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:the-dungeons-of-tharbad",
        "position": [
          229.0,
          -177.0,
          0.0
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
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: the Muddy Cellar 93650 is a room of space:the-dungeons-of-tharbad (the southern instance; tharbad.json and hand_20261115_tharbad_dungeon.json). Undo: drop 93650 from that space. Visual acceptance: pending.
