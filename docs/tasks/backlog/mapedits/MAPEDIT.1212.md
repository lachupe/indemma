---
id: "MAPEDIT.1212"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "91979f0431031a41d0299df63d71d510"
requested_at: "2026-11-25T23:27:17Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 65a9c6fae56af908 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1212 — join northern and this instances! its one space

## Request and captured context

```json
{
  "context": {
    "current_room": "109529",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109529"
  },
  "created_at": "2026-11-25T23:27:17Z",
  "description": "join northern and this instances! its one space",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "91979f0431031a41d0299df63d71d510",
  "rooms": [
    {
      "authored": {
        "centre": [
          354,
          -37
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
          354,
          -37,
          -5
        ]
      },
      "key": "mume:5596205",
      "map_id": "109529",
      "mmapper_cell": [
        361,
        -27,
        0
      ],
      "name": "Troll Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:27:22.652Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: joining two rule spaces of 280 and 120 rooms (the-trollshaws and the-troll-warrens) is a layout job. Not staged.

## Map-edit package 2026-12-21

A cause outside the map data is filed as FIX.1393 (A space named in the cave shell's waves that no longer exists stops the bake).

## Bake 2026-12-22, step 10

The release verify stopped on '109516 down: no arriving spot'. The edit made 109516 half a cell wide over 109512, whose climb stands past its side; the spot was searched there and not again after the shell seated the way inside the room. Repaired in bake/ways by the Bake session (fix/bake1300-arrive-spot-1222 @ a55c4f0cb5); the layout stays. Look in the pictures: 109516 holds a hole down and a slope up in half a cell, and its hole stands about 0.4 cell east of the climb in 109512 under it.

## Which repair

Bake's a55c4f0cb5 replaced the map-edit session's own fix/bake1300-arrive-1222 @ d4ff0d5e71, which stays unmerged.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
