---
id: "MAPEDIT.1136"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a73d61a749e131d325e87105ffae8f36"
requested_at: "2026-11-20T01:12:13Z"
implementers: ["Mapedits", "f2e52c7c-4b4f-5760-984a-1531eee40cce"]
landed: "65489570f3c4 2026-12-22"
landed_work: "65489570f3c4"
asked_user: "2026-12-24 65489570f3c4 390793445c8d39a9 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1136 — move this room to its parent s

## Request and captured context

```json
{
  "context": {
    "current_room": "111727",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "111727"
  },
  "created_at": "2026-11-20T01:12:13Z",
  "description": "move this room to its parent s",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a73d61a749e131d325e87105ffae8f36",
  "rooms": [
    {
      "authored": {
        "centre": [
          586,
          -60
        ],
        "frame": "space:roughly-hewn-tunnel",
        "size": [
          1,
          1
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:roughly-hewn-tunnel",
        "position": [
          586,
          -60,
          0
        ]
      },
      "key": "mume:2665528",
      "map_id": "111727",
      "mmapper_cell": [
        586,
        -60,
        0
      ],
      "name": "Dark Burrow"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T01:12:18.909Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 1, branch mapedit/simple-1127): not specced: 'its parents' is ambiguous; moving 111727 beside the Sleeping Barrack breaks its way down to 111728 directly below. Not staged.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: move Dark Burrow 111727 next to its parent 111726 (the Sleeping Barrack) and move the room below, 111728, with it so the way down stays straight (one stack, one hand move).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
