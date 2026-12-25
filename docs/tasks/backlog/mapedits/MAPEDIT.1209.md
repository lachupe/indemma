---
id: "MAPEDIT.1209"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "fecec2172636b02173cd4724161fc429"
requested_at: "2026-11-25T23:18:24Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 eeae7cc4a795bed7 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1209 — this shop like batch of bags with vegetables is not whast the props say here

## Request and captured context

```json
{
  "context": {
    "current_room": "6075",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "6075"
  },
  "created_at": "2026-11-25T23:18:24Z",
  "description": "this shop like batch of bags with vegetables is not whast the props say here",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "fecec2172636b02173cd4724161fc429",
  "rooms": [
    {
      "authored": {
        "centre": [
          360,
          -57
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
          360,
          -57,
          2.11362099647522
        ]
      },
      "key": "mume:14140064",
      "map_id": "6075",
      "mmapper_cell": [
        360,
        -57,
        0
      ],
      "name": "Dreary Forest"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:18:29.676Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Not staged (2026-11-30 laptop batch, mapedit/batch3-1130, the Trollshaws and the Ettenmoors rim): the "bags with vegetables" are props from the room reading (row:forage.berries, 10 piles of blackberries, drawn as produce) and the HERB flag's furniture set; how berries on a shrub are drawn is the props rule (tools/props_bake.py), not a hand line for one room. Left open.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1386 (Wild berries and fruit are drawn as a grocer's crates).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
