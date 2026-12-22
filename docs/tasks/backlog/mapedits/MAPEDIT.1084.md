---
id: "MAPEDIT.1084"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "36e1eddbdd3e7b659bf04ca699b0a2b5"
requested_at: "2026-11-19T01:18:07Z"
closed: "2026-11-20"
---

# MAPEDIT.1084 — this whole area, like this line of 5 rooms and rooms all s - like 5x4 level may be placed at least 2

## Request and captured context

```json
{
  "context": {
    "current_room": "111809",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111809"
  },
  "created_at": "2026-11-19T01:18:07Z",
  "description": "this whole area, like this line of 5 rooms and rooms all s - like 5x4 level may be placed at least 2n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "36e1eddbdd3e7b659bf04ca699b0a2b5",
  "rooms": [
    {
      "authored": {
        "centre": [
          580,
          -86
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
          580,
          -86,
          2.60190224647522
        ]
      },
      "key": "mume:14581197",
      "map_id": "111809",
      "mmapper_cell": [
        580,
        -86,
        0
      ],
      "name": "Stygian Shadows of an Ominous Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:18:13.173Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The Stygian block is moved two cells north into the cells the channel left (MAPEDIT.1083): the line Stygian Shadows 111802 to Shattered Outcrop 111793 and the rooms south of it down to Dead-end 112015 (18 rooms, 578-582, MMapper -86..-89, now -84..-87), with Tree-top Nest 111781 a storey over 111779. Spec hand_20261119_mirkwood_east.json. Undo: drop the 19 MAPEDIT.1084 room lines. Visual acceptance: pending.
