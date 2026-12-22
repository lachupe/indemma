---
id: "MAPEDIT.1064"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b60aa95be8e50bd7140b14d33f000940"
requested_at: "2026-11-19T00:52:19Z"
closed: "2026-11-20"
---

# MAPEDIT.1064 — unsqueeze and move this room 1n

## Request and captured context

```json
{
  "context": {
    "current_room": "107792",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107792"
  },
  "created_at": "2026-11-19T00:52:19Z",
  "description": "unsqueeze and move this room 1n",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b60aa95be8e50bd7140b14d33f000940",
  "rooms": [
    {
      "authored": {
        "centre": [
          543,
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
          543,
          -76,
          0.615658938884735
        ]
      },
      "key": "mume:14675025",
      "map_id": "107792",
      "mmapper_cell": [
        543,
        -72,
        0
      ],
      "name": "At the Bottom of a Ravine"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:52:24.452Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): At the Bottom of a Ravine 107792 is unsqueezed to a whole cell, half a cell north (543,-75). The ravine room south of it, 107793, takes the whole cell below (543,-76), so their ways north and south and 107793's way south to 107795 still meet. Spec hand_20261119_mirkwood_west.json (applied with --force: it takes over mapedit64-windswept-hills' lines of these rooms). Undo: drop the MAPEDIT.1064 lines. Visual acceptance: pending.
