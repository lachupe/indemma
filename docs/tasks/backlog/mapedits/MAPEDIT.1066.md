---
id: "MAPEDIT.1066"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "1fcb11ce12bc8ad4a700408f57c0e5ce"
requested_at: "2026-11-19T00:53:51Z"
closed: "2026-11-20"
---

# MAPEDIT.1066 — this and room 1s occupy another room, where 107789 sits right now. But just that room, without any o

## Request and captured context

```json
{
  "context": {
    "current_room": "107788",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "107788"
  },
  "created_at": "2026-11-19T00:53:51Z",
  "description": "this and room 1s occupy another room, where 107789 sits right now. But just that room, without any other complex placements",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "1fcb11ce12bc8ad4a700408f57c0e5ce",
  "rooms": [
    {
      "authored": {
        "centre": [
          544.5,
          -74.75
        ],
        "frame": "",
        "size": [
          2,
          0.5
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          544,
          -75,
          2.91355299949646
        ]
      },
      "key": "mume:11804918",
      "map_id": "107788",
      "mmapper_cell": [
        545,
        -70,
        0
      ],
      "name": "Windswept Hills"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:53:56.487Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): Windswept Hills 107788 (a strip two cells wide before) and On a Flat Shelf of Rock 107789 (its way south) share the one cell where 107789 stood: 107788 in the north half and 107789 in the south half of (545,-75.5). 107788 still meets Mirkwood Forest 107787 east. Spec hand_20261119_mirkwood_west.json (--force over mapedit64's lines). Undo: drop the MAPEDIT.1066 lines. Visual acceptance: pending.
