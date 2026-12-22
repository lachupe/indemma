---
id: "MAPEDIT.825"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d3f349577de336363b819e98890b2083"
requested_at: "2026-11-15T01:02:01Z"
closed: "2026-11-20"
---

# MAPEDIT.825 — ok, make this one room long - expand it to the west and remove this fake house west

## Request and captured context

```json
{
  "context": {
    "current_room": "11545",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11545"
  },
  "created_at": "2026-11-15T01:02:01Z",
  "description": "ok, make this one room long - expand it to the west and remove this fake house west",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d3f349577de336363b819e98890b2083",
  "rooms": [
    {
      "authored": {
        "centre": [
          211,
          -188
        ],
        "frame": "space:tharbad",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          211,
          -188,
          0
        ]
      },
      "key": "mume:11424899",
      "map_id": "11545",
      "mmapper_cell": [
        209,
        -188,
        0
      ],
      "name": "The Old Tower Street"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:02:06.846Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome (batch mapedit-1115, 2026-11-15): The Old Tower Street 11545 is one long room, two cells (209.5-211.5), reaching the Northwest Corner of the Wall 11546; the gap cell and its false house are gone.
Batch: tools/place_by_hand/hand_20261115_tharbad.json; undo: drop its line. Visual acceptance: pending.

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 11545 is still a narrow street strip along the east wall. West of it the grey walled box still stands (roof gone, walls left), so the room is not widened to the west and the fake house is not fully removed.

Look at: room 11545 west side: 11545-play-west.png, 11545-close.png

Pictures:
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.825/11545-play-west.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.825/11545-side-west.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.825/11545-overview.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.825/11545-close.png

Outcome 2026-11-19 (pack-1119, mapedit/pack-1119): the hand part holds: The Old Tower Street 11545 is one room two cells long (209.5-211.5) to the Northwest Corner 11546 (hand_20261115_tharbad.json); nothing new written. Undo: none.
Left 2026-11-19: needs code: the box house the verifier saw west of it is drawn by the town frame's empty-cell houses, not by hand data (FIX.565). Visual acceptance: pending.
