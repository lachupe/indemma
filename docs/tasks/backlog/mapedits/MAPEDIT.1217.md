---
id: "MAPEDIT.1217"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9e5208500a4f88bad41954d0c7521b97"
requested_at: "2026-11-25T23:29:55Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1217 — one column here has no proper texture

## Request and captured context

```json
{
  "context": {
    "current_room": "109774",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109774"
  },
  "created_at": "2026-11-25T23:29:55Z",
  "description": "one column here has no proper texture",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "9e5208500a4f88bad41954d0c7521b97",
  "rooms": [
    {
      "authored": {
        "centre": [
          354,
          -13
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -4
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          354,
          -13,
          -4
        ]
      },
      "key": "mume:109219",
      "map_id": "109774",
      "mmapper_cell": [
        359,
        -9,
        0
      ],
      "name": "Hewn Halls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:30:01.076Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.793 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.793 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

No change: the column meant is not identified (no stored picture). Room 109774's column props are all textured models drawn in the wall's stone, and since FIX.793 S5a (71de9c0079, after the request) that is Rock050, so it may already be met (not proven). Second candidate, a guess: the south side's 109773 face and door arch are plain cavekit pieces. Views: pillars:109774:orbit:180:0.6:30, pillars-north:109774:orbit:0:0.6:30, south-door:109774:eyes:180, centre-n:109774:eyes:0. Branch unchanged @ 240a21927b.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
