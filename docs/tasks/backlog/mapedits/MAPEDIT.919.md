---
id: "MAPEDIT.919"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ad415aa4bbf1e97894220092876c528d"
requested_at: "2026-11-17T14:15:47Z"
implementers: ["45e8ce11-64af-40aa-9030-e0956ba2a80d", "mapedit-919"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.919 — north if flickering, like a lot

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
  "created_at": "2026-11-17T14:15:47Z",
  "description": "north if flickering, like a lot",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ad415aa4bbf1e97894220092876c528d",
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
    "received_at": "2026-11-17T14:15:52.901Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Root cause (2026-12-02)

Covered by FIX.796 (the user's root-cause run: storage/rootcause-2026-12-02/). Fix it there, not per room; close this map edit when that ticket's verification on this room passes.

## Map-edit audit 2026-12-22

The House Kit has replaced the mansion since the complaint, and the flickering pair of surfaces was never named. Whether it still flickers is open. The check is now in FIX.1293 (`north:11509:side:north`, slow camera move).

## Session 2026-12-23

No two faces in one plane found in what is drawn now on 11509 north (code, baked rows and mesh bounds; no picture): gate z -0.7..0.7 about the side line, the yard miniature's walls from z 0.8. Overlaps seen on the way, not flicker: the miniature's door slab (z 0.39..1.17) sticks into the gateway and its roof eave (y 4.15) cuts the gate top (y 4.4). The pair of 11-17 stays unnamed. No change; branch claude/mapedit-919-fa48df unchanged at 240a21927b. Seating stays with FIX.1293. Still needed: a slow camera move, views north:11509:side:north and arch:11509:eyes:0.

## Status 2026-12-23

Worked on today, see the outcome noted above. Owed: a picture after the next bake.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
