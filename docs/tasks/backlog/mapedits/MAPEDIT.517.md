---
id: "MAPEDIT.517"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "a8a369b9d13306dd5f6171553a1b8e3d"
requested_at: "2026-11-07T17:49:03Z"
implementers: ["0485f98e-01e9-45dc-905a-9079b73e8a96", "920c6d17-8ad0-4929-8bcc-6df922eaad44", "Mapedits", "mapedit-517"]
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.517 — waterfall is missing!

## Request and captured context

```json
{
  "context": {
    "current_room": "17396",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "17396"
  },
  "created_at": "2026-11-07T17:49:03Z",
  "description": "waterfall is missing!",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "a8a369b9d13306dd5f6171553a1b8e3d",
  "rooms": [
    {
      "authored": {
        "centre": [
          188.0,
          -125.0
        ],
        "frame": "",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "",
        "position": [
          188.0,
          -125.0,
          1.38247287273407
        ]
      },
      "key": "mume:1534118",
      "map_id": "17396",
      "mmapper_cell": [
        188,
        -125,
        0
      ],
      "name": "The Waterfall"
    }
  ],
  "schema_version": 1
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): not a hand fix: The Waterfall (17396) is a cave room with no water room beside it, and a waterfall is drawn only between two rooms where the ground drops; a fall down a room's own closed side into its stream needs a small Waterfalls feature (proposed as a follow-up ticket). Visual acceptance: pending.
Follow-up: FEAT.206 (a waterfall down a room's own closed side).

Capture rooms: 17396

See also (ticket cleanup 2026-12-01): MAPEDIT.312 (it says waterfall, but where?). Same room, related ask: the verifier judges them together.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): main commit 4fd965d67: FEAT.206: a waterfall down a room's own closed side (from MAPEDIT.517)

## Map-edit package 2026-12-21

The cause is not a placement on the map. FEAT.206 covers it; this place is in its note of 2026-12-21.

## Session 2026-12-23

Cause: nothing draws it. A waterfall was only drawn between two rooms with a ground drop, and 17396's only exit is east; the FEAT.206 'on main' stage note is wrong (commit 4fd965d679 only wrote the ticket). Change: new waterfall partner 'wall' (a fall down a side with no exit, rock face behind, spray and pool) and one hand line for 17396, on its WEST side (the words end the cave opposite its east exit and the stream leaves south through rocks; the one-way stream passage from 95233 comes out there). FEAT.206 said south. Branch claude/mapedit-517-b22053 @ ecb5e45ddc. Not run in Godot: tests waterfalls_smoke, waterfall_addons_smoke; views m517:17396:side:west, m517e:17396:eyes:270.

## Outcome 2026-12-24: met

On main since package nb1233 (b0bf5cc589, 2026-12-24). Commit cb0234abcf, a small waterfall down the closed wall. Waits for a picture.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
