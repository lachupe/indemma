---
id: "MAPEDIT.831"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2e5529c0b4d4b04f710ad57a0cc1a641"
requested_at: "2026-11-15T01:06:06Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.831 — wtf is this block in from of the door?

## Request and captured context

```json
{
  "context": {
    "current_room": "12549",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12549"
  },
  "created_at": "2026-11-15T01:06:06Z",
  "description": "wtf is this block in from of the door?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "2e5529c0b4d4b04f710ad57a0cc1a641",
  "rooms": [
    {
      "authored": {
        "centre": [
          260,
          -185
        ],
        "frame": "space:underground-lake-2",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:underground-lake-2",
        "position": [
          260,
          -185,
          0
        ]
      },
      "key": "mume:15687024",
      "map_id": "12549",
      "mmapper_cell": [
        260,
        -185,
        0
      ],
      "name": "Underground Tunnel"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-15T01:06:14.829Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.794 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 12549 W: hidden rock-boulder leaf 2.7x3.4, shell cover, leaf stands 0.92 into the room (window near); kit walls hewn along the side; no gate-rock piece in the side layer. Whether the leaf/cover is the block: not provable from data Owed: a picture after the next bake (FIX.794; tunnel-slit:12549:eyes:270).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
