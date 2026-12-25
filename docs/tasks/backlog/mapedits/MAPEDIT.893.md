---
id: "MAPEDIT.893"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "77384cb242bcb4006d6f772a5916fdde"
requested_at: "2026-11-16T21:20:31Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.893 — south is only covered with this supposedly earth thing. But there is no exit. Its too low, should ne

## Request and captured context

```json
{
  "context": {
    "current_room": "11031",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11031"
  },
  "created_at": "2026-11-16T21:20:31Z",
  "description": "south is only covered with this supposedly earth thing. But there is no exit. Its too low, should never be used as exit separator or side really",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "77384cb242bcb4006d6f772a5916fdde",
  "rooms": [
    {
      "authored": {
        "centre": [
          220,
          -153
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
          220,
          -153,
          1.04067599773407
        ]
      },
      "key": "mume:6785798",
      "map_id": "11031",
      "mmapper_cell": [
        220,
        -153,
        0
      ],
      "name": "A Grazing Pasture"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-16T21:20:41.789Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: triage 2026-12-01: a landing or hand spec names it; verify pictures before the user

## Map-edit package 2026-12-21

The cause is not a placement on the map. FIX.375 covers it; this place is in its note of 2026-12-21.

## Status 2026-12-23

Checked in the baked data of today: it looks met. 11031 S: 100% closed at 1.0 and at 1.7 (was 96%/43%); 34 block + 19 thicket pieces Owed: a picture after the next bake (FIX.375 (confirm m893:11031:side:south)).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
