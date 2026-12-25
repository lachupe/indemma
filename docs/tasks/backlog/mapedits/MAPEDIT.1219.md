---
id: "MAPEDIT.1219"
kind: "mapedit"
status: "done"
priority: "P2"
area: "geometry/presentation"
renamed_from: []
owner: "unassigned"
request_id: "9a6c63c7fbbae1af8ff2b9dd97cbe1f4"
requested_at: "2026-11-25T23:30:55Z"
landed: "83f9b6ab6dbc 2026-12-19"
asked_user: "2026-12-24 83f9b6ab6dbc 601b7ebbd25bc31a the user decided 2026-12-24: \"Prepare mapedit tickets, that we apparently solved, pack them on acceptance page of the board. I will take a look instead of screenshots\""
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# MAPEDIT.1219 — we need better, much better models of the cobwebs

## Request and captured context

```json
{
  "context": {
    "current_room": "109826",
    "overlay_path": "data/world_overlay.json",
    "selected_space": "",
    "selection": "viewed",
    "viewed_room": "109826"
  },
  "created_at": "2026-11-25T23:30:55Z",
  "description": "we need better, much better models of the cobwebs",
  "map": {
    "name": "nazgum-faine-2026-11-25-541dc62a.xml",
    "sha256": "541dc62a232f881647ce7e8a5c87f3fe3ed579436db8f8ac4da54f65a9188dfb",
    "source": "nazgum-faine-2026-11-25-541dc62a.xml"
  },
  "request_id": "9a6c63c7fbbae1af8ff2b9dd97cbe1f4",
  "rooms": [
    {
      "authored": {
        "centre": [
          357,
          -9
        ],
        "frame": "space:the-trollshaws",
        "size": [
          1,
          1
        ],
        "storey": -4
      },
      "display": {
        "frame": "space:the-trollshaws",
        "position": [
          357,
          -9,
          -4
        ]
      },
      "key": "mume:1509542",
      "map_id": "109826",
      "mmapper_cell": [
        362,
        -5,
        0
      ],
      "name": "Pitch-black Corridor"
    }
  ],
  "schema_version": 1,
  "remote": {
    "install": "a0b46cc0",
    "client_version": "",
    "world_key": "",
    "received_at": "2026-11-25T23:31:01.035Z"
  }
}
```

## Processing and acceptance

Process with compatible small requests in one batch. Verify the requested result
for these room keys, record the authored edit/provenance and undo, and link the
shared batch checks/gate. Keep this ticket's visual acceptance separate.

Outcome / batch / undo / visual acceptance: pending.

## Model plan (2026-12-11)

- Thing: `prop:cobweb-sheet-thick`
- Classification: NEW
- Place: map room 109826 Pitch-black Corridor (the Trollshaws); about 449 rooms name webs
- Culture: neutral (spider lairs and abandoned places)
- Tone: grim, dusty, damp, muted
- Existing models checked: assets.py find cobweb, web, spider: no web model (build_cobweb() in object_view.gd is one translucent box and two sticks; data/things/prop/bridge-web is a placeholder)
- Verdict: No cobweb model. New row written, P1 on the room count (300 or more).
- Importance: P1

Waits on model: prop:cobweb-sheet-thick

## Verification hand-off 2026-12-21

Verification captures run as one detached job on the laptop (tools/job.sh verify-682-laptop3: verify_tickets.py capture --local, 61 views, one Godot run). The pictures land in the laptop's storage/ticket-shots/2026-12-21-*/. Next: verify_tickets.py judge on that folder, then apply. The model-generator session is archived; any verifier takes it.

## Retake 2026-12-24

The verifier could not answer from the pictures (tools/verify_tickets.py apply): all four pictures are nearly black (mean brightness 5-7 of 255): small pale web shapes show but the models cannot be judged
Missing view: room 109826, eye height inside the corridor, lit brightly enough to see the cobweb models

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
