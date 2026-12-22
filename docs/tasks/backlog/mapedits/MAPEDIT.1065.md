---
id: "MAPEDIT.1065"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e19e80a221f82bab96919065bf9c71c3"
requested_at: "2026-11-19T00:52:40Z"
closed: "2026-11-20"
---

# MAPEDIT.1065 — this and southern room, move 1n together, squeezed

## Request and captured context

```json
{
  "context": {
    "current_room": "107791",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107791"
  },
  "created_at": "2026-11-19T00:52:40Z",
  "description": "this and southern room, move 1n together, squeezed",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e19e80a221f82bab96919065bf9c71c3",
  "rooms": [
    {
      "authored": {
        "centre": [
          544,
          -75.75
        ],
        "frame": "",
        "size": [
          1,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          544,
          -76,
          0.720533311367035
        ]
      },
      "key": "mume:9549415",
      "map_id": "107791",
      "mmapper_cell": [
        544,
        -72,
        0
      ],
      "name": "In a Narrow Ravine"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:52:45.731Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Read: the squeezed pair at x 544, In a Narrow Ravine 107791 and Top of a Narrow Ravine 107790 (its way north), each moved half a cell north, still squeezed: 107791 in the south half of (544,-75), meeting 107792 west, and 107790 north of it in the strip Windswept Hills left. Spec hand_20261119_mirkwood_west.json (--force over mapedit64's lines). Undo: drop the MAPEDIT.1065 lines. Visual acceptance: pending.
