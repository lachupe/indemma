---
id: "MAPEDIT.498"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "231bddf4bf788f95287745143d80bf89"
requested_at: "2026-11-07T17:33:44Z"
closed: "2026-11-20"
---

# MAPEDIT.498 — this room may be moved 1n

## Request and captured context

```json
{
  "context": {
    "current_room": "11493",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11493"
  },
  "created_at": "2026-11-07T17:33:44Z",
  "description": "this room may be moved 1n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "231bddf4bf788f95287745143d80bf89",
  "rooms": [
    {
      "authored": {
        "centre": [
          217.0,
          -190.0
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
          217.0,
          -190.0,
          0.0
        ]
      },
      "key": "mume:3370452",
      "map_id": "11493",
      "mmapper_cell": [
        217,
        -190,
        0
      ],
      "name": "The Illusionist's House"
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

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): already holds, no edit: The Illusionist's House 11493 stands one north, at 217,-189 (tharbad.json, MAPEDIT.498 line). Undo: drop that line. Visual acceptance: pending.
