---
id: "MAPEDIT.945"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "e3a231d3b04033db7d7b7d5d9aaa4375"
requested_at: "2026-11-17T20:31:03Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.945 — get rid of the huts

## Request and captured context

```json
{
  "context": {
    "current_room": "12864",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "12864"
  },
  "created_at": "2026-11-17T20:31:03Z",
  "description": "get rid of the huts",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "e3a231d3b04033db7d7b7d5d9aaa4375",
  "rooms": [
    {
      "authored": {
        "centre": [
          316,
          -180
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
          316,
          -180,
          1.50220787525177
        ]
      },
      "key": "mume:1157799",
      "map_id": "12864",
      "mmapper_cell": [
        316,
        -180,
        0
      ],
      "name": "Near an Encampment"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T20:31:08.974Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-27 (simple batch worker 2, branch mapedit/simple-1127): the two frontage lean-to huts east of Near an Encampment 12864 are taken out (kind hut suppressed); the capture after shows them gone, the fenced huts, tents and corral stay. If the user meant the fenced huts too, that is a new request. Undo: drop the line. Visual acceptance: pending.

## Verification 2026-11-27: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Log huts and palisade enclosure still visible near the encampment

Look at: 12864 low view

Pictures:
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.945/12864-play-north.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.945/12864-overview.png
- <storage>/ticket-shots/2026-11-27-sweep3/MAPEDIT.945/12864-close.png

Pipeline 2026-12-01 (ticket cleanup): branch mapedit/simple-1127 gone (2026-12-01); back to the open pool.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 12864 suppresses 'hut', only fence_run prop. The palisade and hide tents one cell east are the gem of MAPEDIT.947 (user wish, later) Owed: a picture after the next bake (guard tests/test_specs_apply.py).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
