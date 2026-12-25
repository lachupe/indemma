---
id: "MAPEDIT.771"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d6ab85f731e737ae7ff8715aee2c40a1"
requested_at: "2026-11-14T18:48:21Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.771 — the white rocks to the east cover the entrance into the instance. The entrance is well placed.

## Request and captured context

```json
{
  "context": {
    "current_room": "12353",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12353"
  },
  "created_at": "2026-11-14T18:48:21Z",
  "description": "the white rocks to the east cover the entrance into the instance. The entrance is well placed.",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d6ab85f731e737ae7ff8715aee2c40a1",
  "rooms": [
    {
      "authored": {
        "centre": [
          271,
          -171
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
          271,
          -171,
          -0.431804358959198
        ]
      },
      "key": "mume:14119973",
      "map_id": "12353",
      "mmapper_cell": [
        271,
        -171,
        0
      ],
      "name": "At the Bottom of the Falls"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:48:26.961Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 16 rock/stone pieces on 12353 east leave the middle about 3.8 units clear (FIX.1095, closed 12-23). guard: none Owed: a picture after the next bake (picture MAPEDIT_771:12353:side:east).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
