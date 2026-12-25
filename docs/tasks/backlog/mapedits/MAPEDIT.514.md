---
id: "MAPEDIT.514"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9eda40b6451a2f3fe5a9a79ad15b5790"
requested_at: "2026-11-07T17:47:21Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.514 — this rooms are ALSO part of the instance. Why is it so hard to place all rooms into one and the same

## Request and captured context

```json
{
  "context": {
    "current_room": "101468",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "101468"
  },
  "created_at": "2026-11-07T17:47:21Z",
  "description": "this rooms are ALSO part of the instance. Why is it so hard to place all rooms into one and the same instance",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "9eda40b6451a2f3fe5a9a79ad15b5790",
  "rooms": [
    {
      "authored": {
        "centre": [
          183.0,
          -137.0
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
          183.0,
          -137.0,
          1.17484712600708
        ]
      },
      "key": "mume:970602",
      "map_id": "101468",
      "mmapper_cell": [
        183,
        -137,
        0
      ],
      "name": "The Entrance to the Cave"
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

Outcome 2026-11-07 (batch mapedit-1107-b (branch mapedit/1107-b-followup-2)): the cave behind the Catacombs (14 rooms, 101450-101468, whose one way out is the Entrance's north to 17504) added to the instance on storey -3, its MMapper layout shifted so the Entrance stands right south of 17504. Undo: drop the `add` entries and the lines. Visual acceptance: pending.

Capture rooms: 101468

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): hand spec on main: hand_20261107_barrows.json

## Status 2026-12-23

Checked in the baked data of today: it looks met. 101468, 17504, 101467 in space:the-catacombs (65 rooms); remaining exits out are the ways to the surface or a way down (17396, 17391, 17483, 17501). tests/test_specs_apply.py (hand line only) Owed: a picture after the next bake (none).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
