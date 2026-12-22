---
id: "MAPEDIT.655"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "c11aa55916fc2f5442893fd308b7f687"
requested_at: "2026-11-13T20:44:37Z"
closed: "2026-11-14"
---

# MAPEDIT.655 — north is very likely still high scarp

## Request and captured context

```json
{
  "context": {
    "current_room": "3479",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3479"
  },
  "created_at": "2026-11-13T20:44:37Z",
  "description": "north is very likely still high scarp",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "c11aa55916fc2f5442893fd308b7f687",
  "rooms": [
    {
      "authored": {
        "centre": [
          233.0,
          -67.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          233.0,
          -67.0,
          0.983780562877655
        ]
      },
      "key": "mume:8389799",
      "map_id": "3479",
      "mmapper_cell": [
        233,
        -67,
        0
      ],
      "name": "A Dusty Path"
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

## Outcome 2026-11-14 (batch 3 Midgewaters, branch mapedit/batch3-midgewater)

Fixed (hand land). North of A Dusty Path 3479 is an empty cell (233,-66); a hand summit LH.45 in data/overlays/land_hand.json raises the land there to the scarp's plateau (about 10, the level HS.659 gives Top of Scarp 4311 west of it), steepest on its south side over the path. Undo: drop LH.45 from data/overlays/land_hand.json and bake again. Visual acceptance: pending (no captures taken; heights show after the next bake).
