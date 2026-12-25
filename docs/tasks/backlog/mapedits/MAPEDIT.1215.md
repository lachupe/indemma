---
id: "MAPEDIT.1215"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d361a9aaeba61a81ea40530a42905317"
requested_at: "2026-11-25T23:28:27Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 5221d5497c09a18f the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1215 — also, move close to its parent

## Request and captured context

```json
{
  "context": {
    "current_room": "109785",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109785"
  },
  "created_at": "2026-11-25T23:28:27Z",
  "description": "also, move close to its parent",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "d361a9aaeba61a81ea40530a42905317",
  "rooms": [
    {
      "authored": {
        "centre": [
          360,
          -13
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -3
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          360,
          -13,
          -3
        ]
      },
      "key": "mume:11814178",
      "map_id": "109785",
      "mmapper_cell": [
        370,
        -13,
        0
      ],
      "name": "Confluence of Tunnels"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:28:32.245Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: 'its parent' unclear; its north way is a 2-cell jump and its down way is already beside. Not staged.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
