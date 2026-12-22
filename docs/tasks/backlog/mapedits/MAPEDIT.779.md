---
id: "MAPEDIT.779"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "76a41a3bc3430157ec880b9a2c22933f"
requested_at: "2026-11-14T23:46:35Z"
closed: "2026-11-17"
---

# MAPEDIT.779 — this room may take its full size

## Request and captured context

```json
{
  "context": {
    "current_room": "8056",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8056"
  },
  "created_at": "2026-11-14T23:46:35Z",
  "description": "this room may take its full size",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "76a41a3bc3430157ec880b9a2c22933f",
  "rooms": [
    {
      "authored": {
        "centre": [
          396,
          -26.25
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          0.5
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          396,
          -26,
          -1
        ]
      },
      "key": "mume:8682859",
      "map_id": "8056",
      "mmapper_cell": [
        396,
        -10,
        0
      ],
      "name": "Hall of Fire"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:46:41.025Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Hall of Fire 8056 takes its whole cell (396,-26, storey -1), 1 x 1; its south way still meets 8051.
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop its line. Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The room now fills a full cell, as asked; but flat black slabs and dark pillars stand along its north wall on both sides of the arch, like unlit boxes.

Look at: room 8056, north side, MAPEDIT.779/8056-close.png

Pictures:
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.779/8056-play-north.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.779/8056-play-south.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.779/8056-overview.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.779/8056-close.png
