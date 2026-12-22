---
id: "MAPEDIT.628"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c3b3af51b01c2ceb3decf6b4ff024895"
requested_at: "2026-11-13T19:39:45Z"
closed: "2026-11-14"
---

# MAPEDIT.628 — this room could take full space of the room. it is exactly below the bridge

## Request and captured context

```json
{
  "context": {
    "current_room": "116937",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "116937"
  },
  "created_at": "2026-11-13T19:39:45Z",
  "description": "this room could take full space of the room. it is exactly below the bridge",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c3b3af51b01c2ceb3decf6b4ff024895",
  "rooms": [
    {
      "authored": {
        "centre": [
          215.0,
          -41.75
        ],
        "frame": "",
        "size": [
          1.0,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          215.0,
          -42.0,
          -0.212986156344414
        ]
      },
      "key": "mume:793338",
      "map_id": "116937",
      "mmapper_cell": [
        213,
        -42,
        -1
      ],
      "name": "Muddy Ravine within the Thorns"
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

## Outcome 2026-11-14 (batch 2 Road to Fornost, branch mapedit/batch2-fornost-road)

Muddy Ravine within the Thorns 116937 takes the whole cell (215,-42) under On a Creaking Bridge 116924, which fills the cell too and stands over it (`over`, as the Natural Bridge over a Fissure, MAPEDIT.26); this takes over the half-cell squash of the arrow census A052 (tools/place_by_hand/arrows.json, lines refused there and taken with --force). Undo: drop the 116924 and 116937 lines from tools/place_by_hand/hand_20261114_fornost_road.json (spec hand-20261114-fornost-road), apply tools/place_by_hand/arrows.json again. Visual acceptance: pending.
