---
id: "MAPEDIT.485"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "6dfce02987854e5509819fed292fd4fd"
requested_at: "2026-11-07T17:21:00Z"
landed: "73933b27c102 2026-12-23"
asked_user: "2026-12-24 73933b27c102 c1a71bc34ebb88b6 the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.485 — actually this whole room may be replaced by the model we use for the gateway. I mean, make it bigger

## Request and captured context

```json
{
  "context": {
    "current_room": "11543",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "11543"
  },
  "created_at": "2026-11-07T17:21:00Z",
  "description": "actually this whole room may be replaced by the model we use for the gateway. I mean, make it bigger, place it as room model, make it transpared whe char enters it",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "6dfce02987854e5509819fed292fd4fd",
  "rooms": [
    {
      "authored": {
        "centre": [
          213.0,
          -187.0
        ],
        "frame": "space:tharbad",
        "size": [
          1.0,
          1.0
        ],
        "storey": 0
      },
      "display": {
        "frame": "space:tharbad",
        "position": [
          213.0,
          -187.0,
          0.0
        ]
      },
      "key": "mume:3443327",
      "map_id": "11543",
      "mmapper_cell": [
        213,
        -187,
        0
      ],
      "name": "Inside the North Gate of Tharbad"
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

## Verification 2026-11-16: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> The gatehouse model now is the room and is big, good. But the character inside is hidden under the opaque roof (not transparent when entered). East of the gatehouse the ring wall has a gap with only a low hedge, and a thin dark wall panel with spikes stands alone in the field to the north-east.

Look at: room 11543: 11543-close.png (roof hides the character), 11543-play-north.png (gap right of the gate, dark panel top right)

Pictures:
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.485/11543-play-north.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.485/11543-play-south.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.485/11543-overview.png
- <storage>/ticket-shots/1116-m1115at/MAPEDIT.485/11543-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/town-gates gone (2026-12-01); back to the open pool.

## Decision of the user, 2026-12-22

Asked "Tharbad's north gate: the big gate tower as the whole room?", with a sketch of the choices (the tower at full size, the
tower at two thirds, the south gate's gatehouse), the user answered: "Yes, big tower". So `Tharbad_Gate_Tower` stands as room
11543 at its own size, unscaled, centred on the gate line, see-through while the character stands in it, with a timber gate in
its passage. It was missing because the ring's rule named 11215, the room outside, and the gate's row is 11543.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
