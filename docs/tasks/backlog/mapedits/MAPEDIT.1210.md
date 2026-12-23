---
id: "MAPEDIT.1210"
kind: "mapedit"
status: "needs-verification"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d8488f38050083afcc82df368dedabc0"
requested_at: "2026-11-25T23:25:45Z"
---

# MAPEDIT.1210 — the door north hier does not cover the whole opening or tunnel

## Request and captured context

```json
{
  "context": {
    "current_room": "109510",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109510"
  },
  "created_at": "2026-11-25T23:25:45Z",
  "description": "the door north hier does not cover the whole opening or tunnel",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "d8488f38050083afcc82df368dedabc0",
  "rooms": [
    {
      "authored": {
        "centre": [
          355,
          -40
        ],
        "frame": "space:the-troll-warrens",
        "size": [
          1,
          1
        ],
        "storey": -5
      },
      "display": {
        "frame": "space:the-troll-warrens",
        "position": [
          355,
          -40,
          -5
        ]
      },
      "key": "mume:2221931",
      "map_id": "109510",
      "mmapper_cell": [
        361,
        -31,
        0
      ],
      "name": "Rubble-strewn Grotto"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:25:51.072Z"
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

Checked in the baked data of today: the data cannot decide it. 109510 N: rock kit leaf 2.0x3.65 equals gate-rock opening 2.0x3.65 Owed: a picture after the next bake (FIX.794/FIX.1239; grotto-door:109510:side:north).
