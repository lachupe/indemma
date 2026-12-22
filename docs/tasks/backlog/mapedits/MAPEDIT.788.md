---
id: "MAPEDIT.788"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "f324c60e91a11df74cdf515381114290"
requested_at: "2026-11-14T23:51:43Z"
closed: "2026-11-17"
---

# MAPEDIT.788 — place this room in proper position 1s of its northern room

## Request and captured context

```json
{
  "context": {
    "current_room": "8046",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8046"
  },
  "created_at": "2026-11-14T23:51:43Z",
  "description": "place this room in proper position 1s of its northern room",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "f324c60e91a11df74cdf515381114290",
  "rooms": [
    {
      "authored": {
        "centre": [
          395,
          -28
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -1
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          395,
          -28,
          -1
        ]
      },
      "key": "mume:8861838",
      "map_id": "8046",
      "mmapper_cell": [
        395,
        -14,
        0
      ],
      "name": "Imladris Private Guest Rooms"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:51:48.672Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Imladris Private Guest Rooms 8046 stand directly one cell south of the Grand Hallway 111247 (395,-28), which is a single cell now.
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell); undo: drop its line. Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 8046 stands in line under the room north of it, but its north side is a plain wall with one window and no doorway, so there is no way drawn to its northern room; only the south arch exists.

Look at: room 8046, north side, MAPEDIT.788/8046-side-north.png and 8046-play-north.png

Pictures:
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.788/8046-play-south.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.788/8046-play-north.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.788/8046-side-south.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.788/8046-side-north.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.788/8046-overview.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.788/8046-close.png
