---
id: "MAPEDIT.789"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9c42609c61738f954fe97e8c2d29d16f"
requested_at: "2026-11-14T23:52:19Z"
closed: "2026-11-17"
---

# MAPEDIT.789 — this houses roof is flying in the air

## Request and captured context

```json
{
  "context": {
    "current_room": "8010",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "8010"
  },
  "created_at": "2026-11-14T23:52:19Z",
  "description": "this houses roof is flying in the air",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9c42609c61738f954fe97e8c2d29d16f",
  "rooms": [
    {
      "authored": {
        "centre": [
          397,
          -27
        ],
        "frame": "space:rivendell-2",
        "size": [
          1,
          1
        ],
        "storey": -2
      },
      "display": {
        "frame": "space:rivendell-2",
        "position": [
          397,
          -27,
          -2
        ]
      },
      "key": "mume:16630917",
      "map_id": "8010",
      "mmapper_cell": [
        397,
        -25,
        0
      ],
      "name": "The Courtyard"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T23:52:31.528Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The roof in the air was the rules' house of the Hunter's Guild miniature (the courtyard's east way); that miniature is turned down (MAPEDIT.774), so no house stands there any more.
Batch: spec tools/place_by_hand/hand_20261115_rivendell.json (spec hand-20261115-rivendell). Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Unsure which house was meant; the house west of the courtyard still shows a solid roof over see-through walls, which reads as a roof hovering in the air. The other roofs rest on their walls.

Look at: room 8010, west house, MAPEDIT.789/8010-play-south.png (left)

Pictures:
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.789/8010-play-north.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.789/8010-play-south.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.789/8010-overview.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.789/8010-close.png
