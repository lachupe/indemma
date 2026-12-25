---
id: "MAPEDIT.1134"
kind: "mapedit"
status: "done"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "8db7b481fa95514a6917562eb1c90127"
requested_at: "2026-11-20T01:00:59Z"
implementers: ["920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1134 — when going east from this room it somehow make a full path south then east then north. If this is an

## Request and captured context

```json
{
  "context": {
    "current_room": "106087",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "106087"
  },
  "created_at": "2026-11-20T01:00:59Z",
  "description": "when going east from this room it somehow make a full path south then east then north. If this is an override - it's not required anymore",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "8db7b481fa95514a6917562eb1c90127",
  "rooms": [
    {
      "authored": {
        "centre": [
          530,
          -85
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
          530,
          -85,
          1.98454487323761
        ]
      },
      "key": "mume:10541189",
      "map_id": "106087",
      "mmapper_cell": [
        530,
        -85,
        0
      ],
      "name": "Deep in the Tangle of Mirkwood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:01:07.752Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open. No hand line touches 106087; the only one beside it is MAPEDIT.1059's swap (done, your own ask: 106086 in the north half of (531,-85), 123140 in the south half). (The question is under `## Question for the user`.)

## Answer 2026-12-08

The question: Should that swap be undone so that 106086 stands in its whole cell again and the way east is straight?

The user's words (tools/accept.py, 2026-12-08-2309.json):

> No, the swap is correct. east leads into 106086, which is east and then in the norther part of the eatern room. 
> however going east draws the following animation: the char goes south, then south east, lands south of the eastern room and then goes back north and in the northern part of the room. I can also see the "tracks" of this "fake road".

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1361 (The walk between two rooms joined twice takes the other exit's path), and this ticket waits for it.

## Outcome 2026-12-24: met

Its cause was FIX.1361, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Outcome 2026-12-24: met

Its cause was FIX.1361, whose fix is on main (package nb1233 or before, checked 2026-12-24). Waits for a picture of this place.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
