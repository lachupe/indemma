---
id: "MAPEDIT.910"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "ed2316fe5d31a88ea6bd2bd230d23702"
requested_at: "2026-11-17T13:46:05Z"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.910 — hmm, this room looks full open from the outside. How do we solve this usually? I hesitate to put it 

## Request and captured context

```json
{
  "context": {
    "current_room": "3129",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "3129"
  },
  "created_at": "2026-11-17T13:46:05Z",
  "description": "hmm, this room looks full open from the outside. How do we solve this usually? I hesitate to put it into an instance, but i would like this room to have a nice cover. Shall we wait for cave systems work?",
  "map": {
    "name": "adra-2026-09-20-9c10a6c6.xml",
    "sha256": "9c10a6c64e509b86e19a81cbf1bc5cf185c7580cd80405805c344a6ee39abe83",
    "source": "adra-2026-09-20-9c10a6c6.xml"
  },
  "request_id": "ed2316fe5d31a88ea6bd2bd230d23702",
  "rooms": [
    {
      "authored": {
        "centre": [
          191,
          -80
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
          191,
          -80,
          0.74388587474823
        ]
      },
      "key": "mume:12720272",
      "map_id": "3129",
      "mmapper_cell": [
        191,
        -80,
        0
      ],
      "name": "Tunnel under the Hedge"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-17T13:46:10.610Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Walls worker 2026-11-22 (fix/miniature-walls)

Look 2026-11-22 (o910): 3129 now has its walls (no roof): from outside a walled box. The cover the user asks for is a model or cave question (FEAT), not a wall. Pictures: ../storage/tmp/walls/before1..3 (arch).

## Answer

2026-12-11, answered from the repo; no picture was checked unless a line says so.

- Room 3129 "Tunnel under the Hedge" (the Shire, TUNNEL): a secret passage with a gate east to 17317, door flag; 3130 is west.
- data/overlays/layout_hand.json space:tunnel-under-the-hedge-3129 is display portal, family "" and one cell, entered by 3130 east with a cave icon. Its siblings such as space:tunnel-under-the-wall have family cave. The walls worker 2026-11-22 confirmed: walled box, no roof.
- Reply: no instance and no waiting for cave systems: the closed cave shell (commit ab809b67e3) lids a cave-family space.

### Remaining task

Give space:tunnel-under-the-hedge-3129 family cave (hand line in layout_hand.json via tools/place_by_hand) so the closed shell covers it; confirm by capture from outside; if it still reads as a box, ask for a cover model.

## Decision 2026-12-11 (mapedit-decide-1211)

The user, 2026-12-11: keep open, narrowed to a cover for the room: 3129 is a walled box without a roof and looks fully open from outside; the ask is a roof or cover (a model or cave question), not the walls.

## Status 2026-12-23

Checked in the baked data of today: the data cannot decide it. 3129 is still a cave instance (world_caves, FEAT.212, older than the 12-11 decision) Owed: a picture after the next bake (MAPEDIT_910:3130:orbit:90:0.5:25 plus an inside view of 3129).

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
