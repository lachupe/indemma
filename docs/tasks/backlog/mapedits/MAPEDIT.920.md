---
id: "MAPEDIT.920"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e64c3c93a94d7510c3a16329d7197b36"
requested_at: "2026-11-17T14:16:55Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.920 — also, to the south there is some strange building. Fake one, it does not belong to the city, remove 

## Request and captured context

```json
{
  "context": {
    "current_room": "11509",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11509"
  },
  "created_at": "2026-11-17T14:16:55Z",
  "description": "also, to the south there is some strange building. Fake one, it does not belong to the city, remove it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e64c3c93a94d7510c3a16329d7197b36",
  "rooms": [
    {
      "authored": {
        "centre": [
          211,
          -196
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
          -196,
          0
        ]
      },
      "key": "mume:3153083",
      "map_id": "11509",
      "mmapper_cell": [
        211,
        -197,
        0
      ],
      "name": "Master Road"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T14:17:00.741Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): rule, not a hand edit: the half-timbered house standing in a cut-out of the Master Road pavement near 11509 is the town layout's small house (FEAT.116), not a prop of the room.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. no room, house entry, alley front or street plot found for the cell south; source not identifiable from data Owed: a picture after the next bake (MAPEDIT_920:11509:orbit:180:0.6:50).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
