---
id: "MAPEDIT.1203"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "2b876f0116e1f357568c0f2b0c1fb8cb"
requested_at: "2026-11-25T22:52:41Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 e134c8d9535e5583 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1203 — west is some kind of tower, in sense a caslte, a fort. not just 1 tower

## Request and captured context

```json
{
  "context": {
    "current_room": "5996",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "5996"
  },
  "created_at": "2026-11-25T22:52:41Z",
  "description": "west is some kind of tower, in sense a caslte, a fort. not just 1 tower",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "2b876f0116e1f357568c0f2b0c1fb8cb",
  "rooms": [
    {
      "authored": {
        "centre": [
          347,
          -65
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
          347,
          -65,
          1.93868887424469
        ]
      },
      "key": "mume:11479617",
      "map_id": "5996",
      "mmapper_cell": [
        347,
        -65,
        0
      ],
      "name": "Outside an Old Tower"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T22:52:46.730Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): asks for a model: the tower west of Outside an Old Tower 5996 as a castle or fort (space:a-dirty-livingroom, drawn by the dark_tower icon); a new or other building model is the model track's. Left open.

Map-edit worker, 2026-12-01 (branch mapedit/land-300-1201): left open as before: asks for a model (a castle or fort for the tower west of Outside an Old Tower 5996), the model track's.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
