---
id: "MAPEDIT.769"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a5db81ffb7b622b7f16c08c866317f9f"
requested_at: "2026-11-14T18:43:37Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 95747d4c54b174df the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.769 — WTF happened here? The cliffs should be raising up, not this room dropping like 100m down all at onc

## Request and captured context

```json
{
  "context": {
    "current_room": "120469",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "120469"
  },
  "created_at": "2026-11-14T18:43:37Z",
  "description": "WTF happened here? The cliffs should be raising up, not this room dropping like 100m down all at once. Also room to the east is 120600 and called Deep ditch. So what is happening here with terrain?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a5db81ffb7b622b7f16c08c866317f9f",
  "rooms": [
    {
      "authored": {
        "centre": [
          213,
          -105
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
          213,
          -105,
          0.365149468183517
        ]
      },
      "key": "mume:15714659",
      "map_id": "120469",
      "mmapper_cell": [
        213,
        -105,
        0
      ],
      "name": "Greenway"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:43:46.500Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Worker 2026-12-01 (branch mapedit/land-200-200-1201)

Block B7 (ground: the planes solve). Floors on today's bake: Greenway 120469 at 5.0, north 120468 10.7, south 120504 7.7, west 120471 15.3 (closed, a drop), east Deep Ditch 120600 11.0 (closed): the room is pulled down instead of the land round it rising. Left for the Caves session.

## Canyon rule 2026-12-21

The user decided the default: a walked path across a canyon goes down some, not much, and is never its deepest room (ADR 0451, built by FIX.1400). The hand lines in the map-edit package of 2026-12-21 stay for this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
