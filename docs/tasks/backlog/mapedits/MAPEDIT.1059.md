---
id: "MAPEDIT.1059"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "032144e3a1d7d9404808bcdd80b7e6cf"
requested_at: "2026-11-19T00:30:08Z"
closed: "2026-11-20"
---

# MAPEDIT.1059 — lets try to swap two rooms squeezed in this room, this one goes to the northern border and 123140 go

## Request and captured context

```json
{
  "context": {
    "current_room": "106086",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106086"
  },
  "created_at": "2026-11-19T00:30:08Z",
  "description": "lets try to swap two rooms squeezed in this room, this one goes to the northern border and 123140 goes to the southern",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "032144e3a1d7d9404808bcdd80b7e6cf",
  "rooms": [
    {
      "authored": {
        "centre": [
          531,
          -85.25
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
          531,
          -85,
          1.93444287776947
        ]
      },
      "key": "fp:5d74a244a426",
      "map_id": "106086",
      "mmapper_cell": [
        531,
        -85,
        0
      ],
      "name": "Deep in the Mirkwood Tangle"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-19T00:30:13.854Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): The two rooms squeezed in (531,-85) are swapped: Deep in the Mirkwood Tangle 106086 in the north half, Deep in the Mirkwood Tangle 123140 in the south half (hand lines over the rules' placement). Spec hand_20261119_mirkwood_west.json. Undo: drop the two MAPEDIT.1059 lines. Visual acceptance: pending.
