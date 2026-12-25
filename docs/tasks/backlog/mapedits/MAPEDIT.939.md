---
id: "MAPEDIT.939"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a25883ea154c2cc16144976e4857976a"
requested_at: "2026-11-17T15:23:36Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.939 — this door back north is broken. left and right of the door there are openings. the door itself is li

## Request and captured context

```json
{
  "context": {
    "current_room": "9367",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "9367"
  },
  "created_at": "2026-11-17T15:23:36Z",
  "description": "this door back north is broken. left and right of the door there are openings. the door itself is like 2 low saloon doors?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a25883ea154c2cc16144976e4857976a",
  "rooms": [
    {
      "authored": {
        "centre": [
          466,
          -90
        ],
        "frame": "space:goblin-town",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:goblin-town",
        "position": [
          466,
          -90,
          0
        ]
      },
      "key": "mume:5515499",
      "map_id": "9367",
      "mmapper_cell": [
        466,
        -90,
        0
      ],
      "name": "Dungeon"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T15:23:41.646Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. iron_gate leaf 1.6x2.9 in a 1.6x2.9 arch, kit walls both faces; piece fit not decidable Owed: a picture after the next bake (MAPEDIT_939:9367:side:north).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
