---
id: "MAPEDIT.1133"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "d351625c45fe40b4f32266f60ef77109"
requested_at: "2026-11-20T00:58:29Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1133 — and the boulder does not move

## Request and captured context

```json
{
  "context": {
    "current_room": "108901",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "108901"
  },
  "created_at": "2026-11-20T00:58:29Z",
  "description": "and the boulder does not move",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "d351625c45fe40b4f32266f60ef77109",
  "rooms": [
    {
      "authored": {
        "centre": [
          520,
          -79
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
          520,
          -79,
          2.2291100025177
        ]
      },
      "key": "mume:12528053",
      "map_id": "108901",
      "mmapper_cell": [
        522,
        -73,
        0
      ],
      "name": "Ravaged Mirkwood"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-20T00:58:34.968Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Class

Linked 2026-11-21 (coordinator): white rocks block an exit / do not read as one: the class is FIX.568; fixed with it.

Worker 2026-12-01 (branch mapedit/land-rest-1201): left open: the boulder is the hidden door north's leaf ("a vine- and moss-covered round boulder"); that it does not roll aside when the door opens is door-leaf code (door.gd delayed doors), needs a FIX ticket (with MAPEDIT.1132).

## Map-edit package 2026-12-21

The cause is not a placement on the map. It is filed as FIX.1351 (A round-boulder door rolls only a little, stays in its gap, and is a pale plain stone), and this ticket waits for it.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. roll fix 46746ed86a is on main (client only) Owed: a picture after the next bake (FIX.1351; open the door at 108901 N: m1133:108901:side:north).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
