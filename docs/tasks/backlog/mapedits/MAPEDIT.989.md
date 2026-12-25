---
id: "MAPEDIT.989"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "4bb6f7bd736a9b84f37bc830f1b4457e"
requested_at: "2026-11-18T21:42:15Z"
implementers: ["733d13b3-8928-472e-b467-214d2d491928", "mapedit-989"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.989 — remove the fence to the south!

## Request and captured context

```json
{
  "context": {
    "current_room": "38005",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "38005"
  },
  "created_at": "2026-11-18T21:42:15Z",
  "description": "remove the fence to the south!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "4bb6f7bd736a9b84f37bc830f1b4457e",
  "rooms": [
    {
      "authored": {
        "centre": [
          377,
          -158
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
          377,
          -158,
          41.3586959838867
        ]
      },
      "key": "mume:1829749",
      "map_id": "38005",
      "mmapper_cell": [
        105,
        -240,
        0
      ],
      "name": "Upon the Peak of Zirakzigil"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-18T21:42:21.104Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Handoff 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): tried and not met: suppressing the archway kind in 38005 (the only prop of the room, archway@south) changed nothing in the capture, the dark posts and slabs round Durin's Tower south of the plateau are not that kind; the line is dropped. Needs a look at what the fence is (a side kind or the tower's own surround).

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: the fence is not the room's archway prop (worker 11-27 tried); it needs an off-screen picture to name what draws the dark posts round Durin's Tower (a side kind or the tower's own model) before a hand line can drop it.

## Map-edit package 2026-12-21

A fresh picture comes first; no fix is filed yet. 38005, 2026-11-18: "remove the fence to the south!" Not the room's archway prop (tried on 2026-11-27) and no side piece in the data. Suspected: the rim of the tower's seat in the snow. A picture from 38005 to the south with a dump of the nodes must name it.

## Session 2026-12-23

No change made: the data at hand lays no fence south of 38005; a picture must decide. Read from the laptop's bake (12-23 12:31): no side piece on the lines of 38004-38007 (38004's four lines are held 'model'), the line 38004|38005 has no arch record, no ledge or front stair names the rooms. Model rendered offline from Durins_Tower.glb: a tower on a dark rock skirt with snow, no fence or posts. Not proven: what the workers of 11-27 and 12-01 saw as dark posts (no picture of it was found), and runtime-only geometry. If only the rock skirt reads as a fence, changing it is the user's call (FIX.627 look accepted 11-25). Views: m989:38005:eyes:180 and m989_2:38005:orbit:180:0.45:60 with a node dump. No branch commit (base 240a21927b).

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
