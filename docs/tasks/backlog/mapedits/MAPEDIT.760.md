---
id: "MAPEDIT.760"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "387a0d936c694ad68327b6d07b18195c"
requested_at: "2026-11-14T18:17:03Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.760 — southern wall, its right part in this room is half-transparent. What are this flying pieces??

## Request and captured context

```json
{
  "context": {
    "current_room": "13463",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "13463"
  },
  "created_at": "2026-11-14T18:17:03Z",
  "description": "southern wall, its right part in this room is half-transparent. What are this flying pieces??",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "387a0d936c694ad68327b6d07b18195c",
  "rooms": [
    {
      "authored": {
        "centre": [
          334,
          -183
        ],
        "frame": "space:old-pantry",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:old-pantry",
        "position": [
          334,
          -183,
          0
        ]
      },
      "key": "fp:3873d8ec193c",
      "map_id": "13463",
      "mmapper_cell": [
        334,
        -183,
        0
      ],
      "name": "Old Pantry"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-14T18:17:09.746Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Worker me-1201d, 2026-12-01: block B5 (a side drawn half transparent, FIX.438's kind) and floating pieces (side_closers_census --floating); the census on main's bake lays 8 closing pieces on each of 13463's closed sides (kit building earth); left for the Caves session with its picture.

## Root cause (2026-12-02)

Covered by FIX.792 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 13463 south: earth gate plus walls, all 9 pieces at z 0.0 (FIX.792). guard: none Owed: a picture after the next bake (picture).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
