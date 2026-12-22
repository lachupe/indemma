---
id: "MAPEDIT.763"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "b3dad319f5ba9cb7224db474a07ae12a"
requested_at: "2026-11-14T18:29:53Z"
closed: "2026-12-12"
---

# MAPEDIT.763 — this room has WALL to the east. Why? Why wall?

## Request and captured context

```json
{
  "context": {
    "current_room": "14720",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "14720"
  },
  "created_at": "2026-11-14T18:29:53Z",
  "description": "this room has WALL to the east. Why? Why wall?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "b3dad319f5ba9cb7224db474a07ae12a",
  "rooms": [
    {
      "authored": {
        "centre": [
          349,
          -160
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
          349,
          -160,
          5.60801649093628
        ]
      },
      "key": "mume:15679114",
      "map_id": "14720",
      "mmapper_cell": [
        349,
        -160,
        0
      ],
      "name": "Crevice in the Rock"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:29:59.282Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): needs the user: 14720 (Crevice in the Rock) is an instance walled by its own rock on all sides (the crevice is three feet wide, an overhang); the east side reads as that rock wall. Should the east be open rock, a cliff or something else?

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 14720 "Crevice in the Rock" (Eregion, TUNNEL, data/map/rooms/014.txt): "only about three feet wide ... enclosed by a small overhang". Exits: south 14709, up 14719, down (hidden door "largerock") 109572; none east.
- The game draws every side with no way through as the room's own enclosing rock; for a one-room niche that is the rock wall the player sees. The simple-1127 handoff reached the same reading (instance walled by its own rock).
- Reply: wall because there is no way east; the room words call it a narrow niche in rock. An open east would contradict the map.
- No picture checked by me.
