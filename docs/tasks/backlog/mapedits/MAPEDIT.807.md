---
id: "MAPEDIT.807"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b4d7433b8463d7ce7d8e6202b8ac68bc"
requested_at: "2026-11-15T00:37:17Z"
closed: "2026-11-17"
---

# MAPEDIT.807 — make this and all rooms W N E and instance

## Request and captured context

```json
{
  "context": {
    "current_room": "17234",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17234"
  },
  "created_at": "2026-11-15T00:37:17Z",
  "description": "make this and all rooms W N E and instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b4d7433b8463d7ce7d8e6202b8ac68bc",
  "rooms": [
    {
      "authored": {
        "centre": [
          184,
          -61
        ],
        "frame": "",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          184,
          -61,
          1.25849187374115
        ]
      },
      "key": "mume:1965948",
      "map_id": "17234",
      "mmapper_cell": [
        184,
        -61,
        0
      ],
      "name": "Village Square of Dwaling"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T00:37:22.667Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Village Square 17234 with the General Store 17233, Bakery 17239, the Courtyard of the Waterside Inn 17235 and the Inn's Stables 17238 is one instance (the Waterside Inn 17236 and the Inn's Rooms 17237 are its nested space), entered by the way north from the Fish Market 17242.
Batch: tools/place_by_hand/hand_20261115_dwaling.json (spec hand-20261115-dwaling); undo: drop the two spaces. Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The room and its west, north and east rooms are one instance, as asked; but on the east side two ragged stone wall stubs stand with gaps between this room and the east room, a plain flat green block lies east of the east room, and a hobbit hole with tall black panels round it stands at the south-east (wrong if this is not the Shire).

Look at: room 17234, east side, MAPEDIT.807/17234-close.png and 17234-play-north.png

Pictures:
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.807/17234-play-north.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.807/17234-play-south.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.807/17234-overview.png
- <storage>/ticket-shots/1116-m1115au/MAPEDIT.807/17234-close.png
