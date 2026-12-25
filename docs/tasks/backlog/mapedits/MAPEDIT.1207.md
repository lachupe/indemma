---
id: "MAPEDIT.1207"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "674820e451f33c7e895202c91b3e927d"
requested_at: "2026-11-25T23:07:39Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 e64b1d7064f3b610 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1207 — i think this and eastern rooms may also be a cave

## Request and captured context

```json
{
  "context": {
    "current_room": "110040",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "110040"
  },
  "created_at": "2026-11-25T23:07:39Z",
  "description": "i think this and eastern rooms may also be a cave",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "674820e451f33c7e895202c91b3e927d",
  "rooms": [
    {
      "authored": {
        "centre": [
          357,
          -91
        ],
        "frame": "space:smugglers-burrow",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:smugglers-burrow",
        "position": [
          357,
          -91,
          0
        ]
      },
      "key": "mume:7871354",
      "map_id": "110040",
      "mmapper_cell": [
        357,
        -91,
        0
      ],
      "name": "Smugglers' Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:07:46.337Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: keep open as is; no direction beyond the request itself yet.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
