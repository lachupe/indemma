---
id: "MAPEDIT.481"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2a16ab0fe6e3dfa8a2927252af53b72a"
requested_at: "2026-11-07T17:17:55Z"
closed: "2026-11-20"
---

# MAPEDIT.481 — and actually a wall to the east

## Request and captured context

```json
{
  "context": {
    "current_room": "119659",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "119659"
  },
  "created_at": "2026-11-07T17:17:55Z",
  "description": "and actually a wall to the east",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2a16ab0fe6e3dfa8a2927252af53b72a",
  "rooms": [
    {
      "authored": {
        "centre": [
          209.0,
          -193.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          209.0,
          -193.0,
          0.0
        ]
      },
      "key": "mume:13375",
      "map_id": "119659",
      "mmapper_cell": [
        208,
        -193,
        0
      ],
      "name": "On the Docks"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: On the Docks 119659 has a stone boundary east (and west) in tools/place_by_hand/tharbad.json (MAPEDIT.480/481 line). Undo: drop "east" of its boundaries. Visual acceptance: pending.
