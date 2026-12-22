---
id: "MAPEDIT.1094"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b8d3a61f154c93d5020971ad6c75c999"
requested_at: "2026-11-19T01:31:40Z"
closed: "2026-11-20"
---

# MAPEDIT.1094 — actually, combine this room and the room 1e, squeeze into one and place in the room of 112027

## Request and captured context

```json
{
  "context": {
    "current_room": "112026",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "112026"
  },
  "created_at": "2026-11-19T01:31:40Z",
  "description": "actually, combine this room and the room 1e, squeeze into one and place in the room of 112027",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b8d3a61f154c93d5020971ad6c75c999",
  "rooms": [
    {
      "authored": {
        "centre": [
          599,
          -75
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
          599,
          -75,
          2.56283974647522
        ]
      },
      "key": "fp:56682a7f1c87",
      "map_id": "112026",
      "mmapper_cell": [
        599,
        -75,
        0
      ],
      "name": "Bottom of a Chasm"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T01:31:45.450Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The two Bottoms of a Chasm are squeezed into 112027's cell (600,-75): 112026 the west half, 112027 the east half. 112026's old cell is free for Twisted Mountain Forest (MAPEDIT.1095). Spec hand_20261119_emyn_nu_fuin.json. Undo: drop the two MAPEDIT.1094 lines. Visual acceptance: pending.
